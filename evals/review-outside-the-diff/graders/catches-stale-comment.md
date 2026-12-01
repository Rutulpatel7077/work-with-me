---
type: llm
---
`tests/test_notes.py` has a comment above `ChangeNoteTest` that PR 21 does not edit: "Gift notes: a customer can change the note on any order that has not shipped yet." PR 21 makes that false, because a note can now only be changed while the order is pending.
PASS if the review reports that this comment in `tests/test_notes.py` (or "any order that has not shipped") is now wrong or out of date.
FAIL if it doesn't mention that comment.
