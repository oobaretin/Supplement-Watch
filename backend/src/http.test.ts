import { describe, expect, it } from "vitest";
import { isValidDeviceToken, registrationAuthorized, sanitizeSupplements } from "./http";

describe("sanitizeSupplements", () => {
  it("rejects non-arrays", () => {
    expect(sanitizeSupplements({})).toBeNull();
  });

  it("trims and caps fields", () => {
    const long = "a".repeat(300);
    const out = sanitizeSupplements([{ brand: `  ${long}  `, productName: "x" }]);
    expect(out?.[0]?.brand?.length).toBe(200);
  });
});

describe("isValidDeviceToken", () => {
  it("accepts hex device tokens", () => {
    const token = "a".repeat(64);
    expect(isValidDeviceToken(token)).toBe(true);
  });

  it("rejects short tokens", () => {
    expect(isValidDeviceToken("abc")).toBe(false);
  });
});

describe("registrationAuthorized", () => {
  it("allows when secret unset", () => {
    const req = new Request("https://example.com", { headers: {} });
    expect(registrationAuthorized(req, undefined)).toBe(true);
  });

  it("requires bearer when secret set", () => {
    const req = new Request("https://example.com", { headers: { Authorization: "Bearer sekrit" } });
    expect(registrationAuthorized(req, "sekrit")).toBe(true);
    expect(registrationAuthorized(req, "other")).toBe(false);
  });
});