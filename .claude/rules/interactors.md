---
description: Interactor standards for business workflows
globs:
  - app/interactors/**/*.rb
  - spec/interactors/**/*.rb
alwaysApply: false
---

# Interactor rules

- Put business workflows under `app/interactors/<domain>`.
- Use `Interactor::Organizer` only for multi-step workflows.
- Single-step interactors should inherit from `ApplicationInteractor` when they need context validations.
- Read inputs from `context` and write outputs needed by callers or later steps back to `context`.
- Use ActiveModel validations in the interactor that consumes the validated inputs instead of creating validation-only interactors.
- Use `context.fail!(error: "...")` for expected business failures.
- Keep related database writes inside the step that applies the change and wrap them in `ActiveRecord::Base.transaction`.
- Keep request params, rendering, redirects, and UI concerns out of interactors.
