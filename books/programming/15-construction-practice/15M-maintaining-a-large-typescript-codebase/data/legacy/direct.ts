import { legacyQuote } from "./api";
export const direct = legacyQuote(125, 3);
export function unrelated(legacyQuote: number): number {
    return legacyQuote + 1;
}
