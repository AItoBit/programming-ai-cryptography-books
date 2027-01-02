import { quoteFor } from "./api";
export const direct = quoteFor(125, 3);
export function unrelated(legacyQuote: number): number {
    return legacyQuote + 1;
}
