import * as pricing from "./api";
export const staticQuote = pricing.legacyQuote(200, 4);
export const literal = pricing["legacyQuote"](50, 3);
const key = "legacyQuote" as const;
export const dynamic = pricing[key](80, 2);
export const stable = pricing["taxRate"];
export function unrelated(pricing: {legacyQuote: number}) {
    return pricing["legacyQuote"];
}
