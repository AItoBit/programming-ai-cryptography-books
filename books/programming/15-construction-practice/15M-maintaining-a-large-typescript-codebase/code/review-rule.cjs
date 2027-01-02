"use strict";

function namespaceImport(sourceCode, node, name) {
    for (let scope = sourceCode.getScope(node); scope; scope = scope.upper) {
        const b = scope.set.get(name);
        if (b) {
            return b.defs.some(d => d.type === "ImportBinding"
                && d.node.type === "ImportNamespaceSpecifier"
                && d.parent.source.value === "./api");
        }
    }
    return false;
}

module.exports = {
    meta: {
        type: "problem",
        schema: [],
        messages: { review: "Review computed access to the migrating API before changing its key." },
    },
    create(context) {
        return {
            MemberExpression(node) {
                if (!node.computed || node.object.type !== "Identifier"
                    || !namespaceImport(context.sourceCode, node, node.object.name)) {
                    return;
                }
                if (node.property.type === "Literal" && node.property.value !== "legacyQuote") {
                    return;
                }
                context.report({node, messageId: "review"});
            },
        };
    },
};
