# daiku

The library. See `../AGENTS.md` for the rules and `../daiku-docs/plan.md` for the current
milestone.

| Subpackage | Directory | Compiler | Milestone |
|---|---|---|---|
| `daiku:ir` | `ir/` | stock LDC | 1 |
| `daiku:types` | `types/` | stock LDC | 2 |
| `daiku:hw` | not created yet | forked LDC | 3 |
| `daiku:sim` | not created yet | forked LDC | 4 |

- Unit tests live next to the code, in `unittest` blocks.
- Golden files for the printer live in `ir/test/golden/`.
- `daiku:ir` must not import anything from `daiku:types`.
