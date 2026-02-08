import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "jsr:@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
    const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
    const supabase = createClient(supabaseUrl, serviceRoleKey);

    const body = await req.json();
    const {
      user_id,
      product_id,
      original_transaction_id,
      environment,
      expires_date,
      is_subscription,
    } = body;

    if (!user_id || !product_id) {
      return new Response(
        JSON.stringify({ error: "Missing user_id or product_id" }),
        { status: 400, headers: { ...corsHeaders, "Content-Type": "application/json" } }
      );
    }

    if (is_subscription) {
      // Upsert subscription record
      const { error } = await supabase
        .from("user_subscriptions")
        .upsert(
          {
            user_id,
            product_id,
            status: "active",
            original_transaction_id: original_transaction_id || null,
            expires_date: expires_date || null,
            is_trial: false,
            environment: environment || "production",
            updated_at: new Date().toISOString(),
          },
          { onConflict: "original_transaction_id" }
        );

      if (error) {
        console.error("Subscription upsert error:", error);
        return new Response(
          JSON.stringify({ error: error.message }),
          { status: 500, headers: { ...corsHeaders, "Content-Type": "application/json" } }
        );
      }

      return new Response(
        JSON.stringify({ success: true, type: "subscription" }),
        { headers: { ...corsHeaders, "Content-Type": "application/json" } }
      );
    } else {
      // Consumable: insert balance record
      let amount = 1;
      if (product_id === "com.petpal.chat.50pack") amount = 50;
      if (product_id === "com.petpal.art.single") amount = 1;

      const { error } = await supabase
        .from("user_consumable_balance")
        .insert({
          user_id,
          product_id,
          remaining: amount,
          transaction_id: original_transaction_id || null,
        });

      if (error) {
        console.error("Consumable insert error:", error);
        return new Response(
          JSON.stringify({ error: error.message }),
          { status: 500, headers: { ...corsHeaders, "Content-Type": "application/json" } }
        );
      }

      return new Response(
        JSON.stringify({ success: true, type: "consumable", amount }),
        { headers: { ...corsHeaders, "Content-Type": "application/json" } }
      );
    }
  } catch (err) {
    console.error("verify-receipt error:", err);
    return new Response(
      JSON.stringify({ error: String(err) }),
      { status: 500, headers: { ...corsHeaders, "Content-Type": "application/json" } }
    );
  }
});
