const brands = new Set(["M4A ", "M4B ", "isom", "mp42", "mp41", "iso2"]);
export function isM4a(header: Uint8Array, size: number): boolean {
  if (header.length < 16 || size > 10485760 || size < 16) return false;
  const length = new DataView(
    header.buffer,
    header.byteOffset,
    header.byteLength,
  ).getUint32(0);
  const tag = (i: number) => String.fromCharCode(...header.subarray(i, i + 4));
  if (length < 16 || length > size || length % 4 !== 0 || tag(4) !== "ftyp") {
    return false;
  }
  if (brands.has(tag(8))) return true;
  for (let i = 16; i + 4 <= Math.min(length, header.length, 32); i += 4) {
    if (brands.has(tag(i))) return true;
  }
  return false;
}
