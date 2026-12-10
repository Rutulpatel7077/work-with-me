# Test quality: check each assertion

Loaded by the review skill's **Tests** check, and by step 6 when fixes add tests.

"Would the test fail if the change were reverted?" is too weak. Any test that renders a newly added component fails on revert, however loose its assertions are. Judge each assertion against a targeted break of the behavior it names: if you broke exactly that behavior, would this line fail?

## Assertions that pass on broken code

Flag each one and name the stronger form:

- **A test that can't fail as set up.** Its input never reaches the branch the test is named for (an earlier check or fast path returns first, a stand-in sets a value the code reads from somewhere else, the asserted item is there for every input), or right and broken code agree on it (a boundary where two ways of counting give the same number, an environment that lacks the behavior, such as a browser API the DOM emulator doesn't implement or a timezone variable the runner ignores). For each test named for a case, trace its input to the line that case runs, through every check before it, including older rules, lookup tables, and defaults outside the diff. If you can't, prove it with the mutation step below.
- **Negated-only checks.** `not.toHaveClass('negative')`, `not.toBeInTheDocument()`, `assertNotIn`, `not.toContain`. They pass when the thing is absent for any reason, including the feature silently not rendering. Pair each with a positive twin: `toHaveClass('positive')`, the exact element that should be there instead.
- **Counts.** `getAllBy…().toHaveLength(2)`, `assert len(rows) == 2`. A count pins whatever happens to render, including a known duplicate, and fails the day someone fixes it. Find the specific element and assert its exact content.
- **Presence instead of value.** `toBeInTheDocument()`, `is not None`, `toBeTruthy()` where the requirement names a value. Assert the value.
- **Config with no value assertion.** Column definitions, field-to-formatter maps, route tables, and permission maps are logic even though they have no branches. A test that checks only the headers or keys lets a value land in the wrong column. Assert at least one full row or entry, value by value, and the empty or missing case (gap marker, fallback text).
- **Test data wider than the domain.** A helper, seed builder, or per-type loop that takes a plain string where the code has a type of known values. A typo then seeds a value the product never has, and when the code under test only compares against one member, every assertion still passes. Type the parameter and the loop as the domain type. Prove it by putting a typo in one value: the type checker must fail.
- **Expected values derived from the code under test**, or from data the test built itself. Derive them from the requirement.
- **State found through styling.** Selecting by `data-state`, a class name, or a test id when the behavior is visible by role and name. It hides accessibility gaps; see the review's Accessibility check.
- **Weakened during a refactor.** An existing assertion loosened, swapped for a styling check, or deleted to make a refactor pass. Diff the test files against the base for this.

## Tests at the wrong layer

Unit tests of helpers can all pass while the feature is broken where the pieces meet. Flag each one and name the missing test:

- **Wiring with no test through it.** A new endpoint, error-to-status mapping, middleware registration, or hand-written query needs one test through the real handler or database, and it must fail when the registration is removed. An operation that claims to be atomic needs a test that the rollback happens. Code that gathers the inputs of a rule tested elsewhere (a hook or handler building its state) needs a test there for each outcome, the denied one included, that fails when one input is dropped.
- **Mocked in every test that touches it.** When a new module, guard, or child component is mocked wherever it appears, nothing runs its real logic. Ask for one test that does, including the guard's own branches. A test of a flagged path turns the flag itself on or off, not a prop that stands in for it.
- **A stand-in stuck on one answer.** A test double that reports state the caller acts on (loading, failed, busy, the active mode) but gives the same answer in every test leaves the caller's handling of every other answer unrun. Tests of the helper it feeds don't cover this: they build their own inputs, so the caller can pass one dependency's failure flag where another's belongs with every test green. Ask for one test through the caller per answer it handles, with the double set to that answer.
- **State that leaks between tests.** Spies, fake timers, mocks, and environment variables restored at the end of the test body instead of in `afterEach`, so a failed assertion leaks them into the next test. Module-level state or a shared cache that makes tests pass only in one order, or pass by hitting the cache.

## Prove it bites

When you can't tell by reading whether an assertion would catch a break, mutate the code once, run only that test, then restore:

```bash
cp <file> <scratch>/orig            # keep a copy
# make one targeted break: point a column at the wrong field, drop a fallback, flip a class
<repo's single-test command> <test file>   # must FAIL
cp <scratch>/orig <file>            # restore, then confirm: git diff --quiet -- <file>
```

To check that a whole test file guards the change, run it against the base version of the source: `git show <base>:<file> > <file>`, run the test, then restore with `git checkout -- <file>`. That restores the index copy, so only do it when the change is committed or staged.

Report each weak assertion as a **Should fix** with the stronger assertion written out, and say whether you proved it with a mutation.
