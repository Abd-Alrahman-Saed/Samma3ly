import { dispatch } from "../_shared/fcm_client.ts";

Deno.serve((req) =>
  dispatch(
    req,
    Deno.env.get("INTERNAL_DISPATCH_SECRET"),
    Deno.env.get("FIREBASE_SERVICE_ACCOUNT_JSON"),
  )
);
