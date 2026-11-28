import { describe, expect, it } from "vitest";
import { matchSupplements } from "./matcher";

describe("matchSupplements", () => {
  it("matches brand in recalling firm", () => {
    const matches = matchSupplements(
      [{ id: "1", brand: "Garden of Life", productName: "Probiotic" }],
      [
        {
          id: "r1",
          recallingFirm: "Garden of Life LLC",
          productDescription: "Dietary supplement powder",
        },
      ]
    );
    expect(matches.length).toBeGreaterThan(0);
    expect(matches[0].confidence).not.toBe("low");
  });
});