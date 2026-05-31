---
name: "source-command-writing-specs"
description: "Standards for writing specs in this project"
---

# source-command-writing-specs

Use this skill when the user asks to run the migrated source command `writing-specs`.

## Command Template

# Writing specs

Use RSpec with FactoryBot.

1. Put Rails-backed specs under `spec/` and require `rails_helper`.
2. Use factories from `spec/factories` instead of fixtures.
3. Keep each factory valid by default.
4. Override only the fields needed for the behavior under test.
5. Define reusable setup with `let`.
6. Define setup side effects with `before` and cleanup side effects with `after`.
7. Do not define setup variables inside `it` blocks.
8. Keep `it` blocks focused on executing behavior and expectations.
9. Prefer behavior-focused example names.
10. Test the public contract of the object, not private methods.
11. For interactors, cover:
   - success or failure result
   - context values returned to callers
   - database records created or not created
   - persisted user balance and tier changes
12. For request/API specs, cover:
   - status code
   - response JSON shape
   - one representative success path
   - representative validation or authorization failures

Avoid brittle assertions on unrelated attributes.
