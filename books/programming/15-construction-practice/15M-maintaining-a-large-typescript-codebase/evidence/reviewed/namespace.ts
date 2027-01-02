import * as pricing from "./api";
export const staticQuote = pricing.quoteFor(200, 4);
export const literal = pricing["quoteFor"](50, 3);
const key = "quoteFor" as const;
export const dynamic = pricing[key](80, 2);
export const stable = pricing["taxRate"];
export function unrelated(pricing: {legacyQuote: number}) {
    return pricing["legacyQuote"];
}
