# Worked examples

Past findings and the check that should have decided each one. Calibrate against them before grading.

1. **`unreachable`.** A finding said a function crashed on the input `[{}]`, and it was posted at medium. The producer's schema rejects empty objects before the data reaches that code, so no real input gets there. The comment was deleted.
2. **`not-from-pr`.** A finding called a response field a data leak, and it was posted. The base branch already returned the same data to the same caller, so the PR introduced nothing. The comment was walked back.
3. **`wrong`, from product context.** A finding asked for translation support in a component. The app ships in English only.
4. **`wrong`, from reading one more line.** A finding called a React `key` redundant. The key sat on the element that the `map` callback returns directly, where React requires it.
5. **Ask, low.** A finding said that when a background job insert fails right after an attempt counter goes up, the email that job sends is lost for the rest of the window. It was graded medium. The spec chose "send on exactly the Nth attempt", and the failure case was a side effect it never addressed, so the finding passes `intended`. The insert takes two plain strings, so a validation error cannot happen. That leaves a raised database error in the milliseconds after a lookup on the same database succeeded. The mechanism is real and the trigger is rare.
