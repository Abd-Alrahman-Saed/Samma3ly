// Verify fixed-size MACs using Web Crypto instead of comparing header strings.
export async function authorized(
  req: Request,
  header: string,
  secret: string | undefined,
): Promise<boolean> {
  const candidate = req.headers.get(header);
  if (!secret?.trim() || !candidate) return false;
  const key = await crypto.subtle.generateKey(
    { name: "HMAC", hash: "SHA-256" },
    false,
    ["sign", "verify"],
  );
  const encoder = new TextEncoder();
  const expected = await crypto.subtle.sign(
    "HMAC",
    key,
    encoder.encode(secret),
  );
  return await crypto.subtle.verify(
    "HMAC",
    key,
    expected,
    encoder.encode(candidate),
  );
}
