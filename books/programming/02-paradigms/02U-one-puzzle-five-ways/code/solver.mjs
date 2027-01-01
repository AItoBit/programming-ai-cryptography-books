// A 64-bit set of assignments, intersected with masks for individual rules.
import { readFileSync } from 'node:fs';

const assignments = Array.from({length: 64}, (_, i) => [i >> 4, (i >> 2) & 3, i & 3]);
const fromPredicate = predicate => assignments.reduce(
  (set, assignment, i) => predicate(assignment) ? set | (1n << BigInt(i)) : set, 0n);
const domainRows = Array.from({length:3}, (_, i) =>
  Array.from({length:16}, (_, mask) => fromPredicate(row => Boolean(mask & (1 << row[i])))));
const edges = [[0,1],[0,2],[1,2]];
const order = [[0,1],[0,2],[1,0],[1,2],[2,0],[2,1]];
const unequal = edges.map(([a,b]) => fromPredicate(row => row[a] !== row[b]));
const earlier = order.map(([a,b]) => fromPredicate(row => row[a] < row[b]));

function restrict(rules, mask, initial) {
  return rules.reduce((set, rule, i) => mask & (1 << i) ? set & rule : set, initial);
}

function solve(ma, mb, mc, d, p) {
  const feasible = restrict(earlier, p, restrict(unequal,d,domainRows[0][ma] & domainRows[1][mb] & domainRows[2][mc]));
  return assignments.filter((_,i) => feasible & (1n << BigInt(i)));
}

for (const line of readFileSync(process.argv[2], 'utf8').trimEnd().split(/\r?\n/)) {
  const [id, ma, mb, mc, d, p] = line.split(',').map(Number);
  const solutions = solve(ma, mb, mc, d, p);
  process.stdout.write(id + ',' + solutions.map(row => row.join(':')).join('|') + '\n');
}
