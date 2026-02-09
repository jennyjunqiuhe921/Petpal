import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "jsr:@supabase/supabase-js@2";
import {
  verifyAppleJWS,
  type AppleNotificationPayload,
  type AppleTransactionPayload,
} from "../_shared/apple-jws-verify.ts";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
};

function jsonResponse(data: unknown, status = 200) {
  return new Response(JSON.stringify(data), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
  const supabase = createClient(supabaseUrl, serviceRoleKey);

  try {
    const body = await req.json();
    const { signedPayload } = body;

    if (!signedPayload) {
      return jsonResponse({ error: "Missing signedPayload" }, 400);
    }

    // 1. Verify the outer notification JWS
    let notification: AppleNotificationPayload;
    try {
      notification = await verifyAppleJWS<AppleNotificationPayload>(
        signedPayload,
      );
    } catch (verifyError) {
      console.error("Notification JWS verification failed:", verifyError);
      return jsonResponse(
        { error: "JWS verification failed", detail: String(verifyError) },
        403,
      );
    }

    const notificationType = notification.notificationType;
    const subtype = notification.subtype || null;

    console.log(
      `📩 Apple Notification: ${notificationType}${subtype ? ` (${subtype})` : ""}`,
    );

    // 2. Verify and decode the signed transaction info
    let txPayload: AppleTransactionPayload | null = null;
    const signedTransactionInfo = notification.data?.signedTransactionInfo;

    if (signedTransactionInfo) {
      try {
        txPayload = await verifyAppleJWS<AppleTransactionPayload>(
          signedTransactionInfo,
        );
      } catch (txVerifyError) {
        console.error("Transaction JWS verification failed:", txVerifyError);
      }
    }

    const originalTransactionId =
      txPayload?.originalTransactionId || txPayload?.transactionId || null;
    const productId = txPayload?.productId || null;

    // 3. Log the notification for audit trail
    await supabase.from("apple_notification_log").insert({
      notification_type: notificationType,
      subtype,
      original_transaction_id: originalTransactionId,
      product_id: productId,
      raw_payload: JSON.stringify(notification),
    });

    // 4. Process based on notification type
    if (originalTransactionId) {
      switch (notificationType) {
        case "DID_RENEW":
        case "SUBSCRIBED": {
          // Subscription renewed or started — update expiration and status
          const expiresDate = txPayload?.expiresDate
            ? new Date(txPayload.expiresDate).toISOString()
            : null;

          await supabase
            .from("user_subscriptions")
            .update({
              status: "active",
              expires_date: expiresDate,
              updated_at: new Date().toISOString(),
            })
            .eq("original_transaction_id", originalTransactionId);

          console.log(`✅ Subscription renewed: ${originalTransactionId}`);
          break;
        }

        case "EXPIRED":
        case "DID_FAIL_TO_RENEW": {
          // Subscription expired or failed to renew
          const newStatus =
            notificationType === "EXPIRED" ? "expired" : "billing_retry";

          await supabase
            .from("user_subscriptions")
            .update({
              status: newStatus,
              updated_at: new Date().toISOString(),
            })
            .eq("original_transaction_id", originalTransactionId);

          console.log(
            `⚠️ Subscription ${notificationType}: ${originalTransactionId}`,
          );
          break;
        }

        case "REFUND": {
          // User got a refund — revoke access
          if (
            productId &&
            (productId.includes("premium") ||
              productId.includes("autorenew") ||
              productId.includes("annual") ||
              productId.includes("monthly"))
          ) {
            await supabase
              .from("user_subscriptions")
              .update({
                status: "refunded",
                updated_at: new Date().toISOString(),
              })
              .eq("original_transaction_id", originalTransactionId);
          } else {
            // Consumable refund — zero out the balance for this transaction
            await supabase
              .from("user_consumable_balance")
              .update({ remaining: 0 })
              .eq("transaction_id", txPayload?.transactionId || originalTransactionId);
          }

          console.log(`💸 Refund processed: ${originalTransactionId}`);
          break;
        }

        case "REVOKE": {
          // Family sharing revoked or similar
          await supabase
            .from("user_subscriptions")
            .update({
              status: "revoked",
              updated_at: new Date().toISOString(),
            })
            .eq("original_transaction_id", originalTransactionId);

          console.log(`🚫 Subscription revoked: ${originalTransactionId}`);
          break;
        }

        case "GRACE_PERIOD_EXPIRED": {
          await supabase
            .from("user_subscriptions")
            .update({
              status: "expired",
              updated_at: new Date().toISOString(),
            })
            .eq("original_transaction_id", originalTransactionId);

          console.log(
            `⏰ Grace period expired: ${originalTransactionId}`,
          );
          break;
        }

        default:
          console.log(
            `ℹ️ Unhandled notification type: ${notificationType}`,
          );
      }
    }

    // Apple expects a 200 response to acknowledge receipt
    return jsonResponse({ success: true });
  } catch (err) {
    console.error("apple-server-notifications error:", err);
    // Still return 200 to prevent Apple from retrying indefinitely
    // Log the error for debugging
    return jsonResponse({ success: false, error: String(err) });
  }
});
