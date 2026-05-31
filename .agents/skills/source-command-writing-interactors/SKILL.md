---
name: "source-command-writing-interactors"
description: "How to write interactors in this codebase"
---

# source-command-writing-interactors

Use this skill when the user asks to run the migrated source command `writing-interactors`.

## Command Template

# Writing interactors

Interactors hold business workflows that should not live in controllers or views.

1. Place interactors under `app/interactors/<domain>`.
2. Use `ApplicationInteractor` as the base class for single-step interactors that need context validation.
3. Use ActiveModel validations inside the interactor that consumes the validated inputs.
4. Do not create validation-only interactors.
5. Use `Interactor::Organizer` only for workflows composed from multiple steps.
6. Read inputs from `context`.
7. Write outputs needed by later steps or callers back to `context`.
8. Use `context.fail!(error: "...")` for expected business failures that are not covered by ActiveModel validations.
9. Keep database writes in the step that applies the change.
10. Wrap related writes in `ActiveRecord::Base.transaction`.
11. Keep controllers thin: they call the interactor and map success/failure to HTTP responses.

Transaction processing pattern:

1. `Transactions::CalculatePoints` validates transaction inputs and calculates earned points.
2. `Transactions::Apply` validates required calculated context, persists user balance changes, and creates the transaction.
3. `Transactions::Process` organizes the workflow.

Do not put request params, rendering, redirects, or UI concerns inside interactors.
