import { direct, unrelated as localValue } from "./direct";
import { alias } from "./alias";
import { staticQuote, literal, dynamic, stable, unrelated } from "./namespace";
console.log(JSON.stringify({direct,alias,staticQuote,literal,dynamic,stable,
                            localValue:localValue(9),unrelated:unrelated({legacyQuote: 7})}));
