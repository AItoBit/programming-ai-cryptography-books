import assert from 'node:assert/strict';

const base = {
  adjust(x) { return x; },
  cost(x) { return ['Base', this.adjust(x) + 1]; },
};
const child = {
  __proto__: base,
  adjust(x) { return 2 * x; },
  cost(x) { return ['Child', this.adjust(x) + 10]; },
  parentCost(x) { return super.cost(x); },
};
const leaf = Object.create(child);
const sibling = Object.create(base);

function invoke(receiver, selector, input) {
  const method = Reflect.get(receiver, selector);
  return typeof method === 'function'
    ? Reflect.apply(method, receiver, [input])
    : ['missing', '-'];
}

function emit(phase, label, receiver, selector) {
  const [owner, value] = invoke(receiver, selector, 3);
  console.log([phase, label, owner, value].join(','));
}

emit('virtual', 'base', base, 'cost');
emit('virtual', 'child', child, 'cost');
emit('virtual', 'leaf', leaf, 'cost');
emit('virtual', 'sibling', sibling, 'cost');
emit('parent', 'leaf', leaf, 'parentCost');
emit('lookup', 'leaf', leaf, 'unimplemented');
assert.equal(Object.hasOwn(leaf, 'cost'), false);
child.cost = function cost(x) { return ['PatchedChild', this.adjust(x) + 100]; };
emit('replacement', 'leaf', leaf, 'cost');
emit('replacement', 'base', base, 'cost');
