import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "jsr:@supabase/supabase-js@2";
import {
  verifyAppleJWS,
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

  try {
    const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
    const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
    const supabase = createClient(supabaseUrl, serviceRoleKey);

    const body = await req.json();
    const { jws_representation, user_id } = body;

    if (!jws_representation || !user_id) {
      return jsonResponse(
        { error: "Missing jws_representation or user_id" },
        400,
      );
    }

    // 1. Verify the Apple JWS signature and extract payload
    let txPayload: AppleTransactionPayload;
    try {
      txPayload = await verifyAppleJWS<AppleTransactionPayload>(
        jws_representation,
      );
    } catch (verifyError) {
      console.error("JWS verification failed:", verifyError);
      return jsonResponse(
        { error: "JWS verification failed", detail: String(verifyError) },
        403,
      );
    }

    console.log("✅ JWS verified:", {
      productId: txPayload.productId,
      transactionId: txPayload.transactionId,
      environment: txPayload.environment,
    });

    // 2. Extract fields from verified payload
    const productId = txPayload.productId;
    const transactionId = txPayload.transactionId;
    const originalTransactionId = txPayload.originalTransactionId;
    const environment = txPayload.environment || "Production";
    const expiresDate = txPayload.expiresDate
      ? new Date(txPayload.expiresDate).toISOString()
      : null;
    const txType = txPayload.type || "";

    const isSubscription =
      txType === "Auto-Renewable Subscription" ||
      txType === "Non-Renewing Subscription" ||
      productId.includes("premium");

    // 3. Write to database based on product type
    if (isSubscription) {
      const { error } = await supabase.from("user_subscriptions").upsert(
        {
          user_id,
          product_id: productId,
          status: "active",
          original_transaction_id: originalTransactionId || transactionId,
          expires_date: expiresDate,
          is_trial: false,
          environment,
          updated_at: new Date().toISOString(),
        },
        { onConflict: "original_transaction_id" },
      );

      if (error) {
        console.error("Subscription upsert error:", error);
        return jsonResponse({ error: error.message }, 500);
      }

      return jsonResponse({
        success: true,
        type: "subscription",
        product_id: productId,
      });
    } else {
      // Consumable
      let amount = 1;
      if (productId === "com.petpal.chat.50pack") amount = 50;

      const { error } = await supabase.from("user_consumable_balance").insert({
        user_id,
        product_id: productId,
        remaining: amount,
        transaction_id: transactionId || originalTransactionId,
      });

      if (error) {
        console.error("Consumable insert error:", error);
        return jsonResponse({ error: error.message }, 500);
      }

      return jsonResponse({
        success: true,
        type: "consumable",
        product_id: productId,
        amount,
      });
    }
  } catch (err) {
    console.error("verify-receipt error:", err);
    return jsonResponse({ error: String(err) }, 500);
  }
});
