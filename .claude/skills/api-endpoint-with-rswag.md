# Skill: Create an API endpoint with rswag

Use this skill when adding or changing a public JSON API endpoint.

## Steps

1. Add the route under `namespace :api` and the current API version.
2. Add a controller under `app/controllers/api/v1` that inherits from `ActionController::API`.
3. Keep controller logic thin: permit params, authorize when needed, call an interactor, and render JSON.
4. Load records in private `set_*` methods and call them through `before_action` for the endpoint actions that need them.
5. Use `find` instead of `find_by` when a missing record should be treated as a request error.
6. Handle missing records with `rescue_from ActiveRecord::RecordNotFound` and return a JSON `404 Not Found` response.
7. Put business logic in an interactor, not in the controller or model.
8. Add or update a regular request spec under `spec/requests` for endpoint behavior.
9. Add or update an rswag spec under `spec/integration`.
10. In the rswag spec, define path, verb, tags, consumes, produces, request parameters, response schemas, and success/failure examples.
11. Use FactoryBot to prepare test data through `let` declarations.
12. Keep setup variables out of `it` blocks; use `let`, `before`, and `after` for setup.
13. Run the endpoint specs and generate Swagger docs.

## Commands

```bash
bundle exec rspec spec/integration
bundle exec rspec spec/requests
bundle exec rails rswag:specs:swaggerize
```

## Checklist

- The endpoint returns JSON only.
- Record lookup is done through `before_action` callbacks and private `set_*` methods.
- Missing records return a JSON `404 Not Found` response.
- The interactor handles business rules.
- The request spec covers success and behavior failures such as validation errors and missing records.
- Request spec setup uses `let`, `before`, and `after` instead of local setup variables inside `it` blocks.
- The rswag spec covers success and at least one failure case.
- The generated Swagger schema matches the actual response body.
