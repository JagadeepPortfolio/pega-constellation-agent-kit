# App Spec (v0.1)

One YAML (or JSON) file describes the application: applications and layers, data objects, case types (stages, steps, routing, views), personas and access, data pages, reports and insights, integrations, configuration, tests and design decisions. `app-spec.schema.json` defines it.

```bash
python3 generators/spec_lib.py my-app.yaml                 # validate: schema + cross-references
export PEGA_WORKDIR=/path/to/project                       # where generated files go (config/pega.env sets it)
python3 generators/gen_build_plans.py my-app.yaml          # plan/<app>/D..-*.sh, C..-*.sh + .expect, RUN-ORDER.txt
python3 generators/gen_tasks.py my-app.yaml                # BUILD-TASKS.xlsx (needs openpyxl)
python3 generators/gen_design_docs.py my-app.yaml          # DESIGN.md (Mermaid ERD, case design, security matrix)
python3 generators/gen_test_plan.py my-app.yaml            # tests/TEST-PLAN.md + scenarios.json
```

Generated plans (`plan/<app>/`), in `RUN-ORDER.txt` order:
- **Data model** (safe to re-run): `D<NN>-<Object>.sh`, `C<NN>-<CaseType>.sh`.
- **Security** (`APPROVED=yes`, resume with `FROM=n`): `W01-work-queues.sh`, `S<NN>-<Persona>.sh`.
- **Configuration:** `K01-configuration.sh`.

Case lifecycles (stages and steps) are built in App Studio or imported from Blueprint; the tracker lists them as tasks.

## Conventions
- **Names:** `rule_name` of an application (default: its ruleset, else its id) prefixes access groups (`<rule_name>:<PersonaLabelNoSpaces>`) and work queues (`<rule_name>:<QueueNameNoSpaces>`). `project.org/division/unit` feed operators and queues.
- **Ids** are Pega names: letters, digits and `_`, starting with a letter.
- **Class names:**
  - Data objects become `<class_prefix>-Data-<id>` and case types `<class_prefix>-Work-<id>`. Set `class` to override.
  - A subclass (`parent`) becomes `<parent class>-<label>`, so its label must be a valid class segment.
- **References:**
  - `data-ref` / `embedded` targets must be data objects in the same application or in one it is `built_on`.
  - `case-ref` targets are case types.
  - Add `list: true` for list cardinality.
- **Picklists:** use `options` for local choices, or `source: D_X` for a data page. Plans defer data-page picklists to the view step.
- **Calculated fields** (`calc`) are created as normal fields. The tracker adds a separate declare-expression task for each.
- **YAML trap:** inside `{ … }` an unquoted comma starts a new key. Quote any text that contains commas. The validator reports the stray key.

## Field types → App Studio
| Spec | App Studio | In data object plans |
|---|---|---|
| text, paragraph, integer, decimal, date, datetime, boolean, email, phone, address, user | Text (single line), Text (paragraph), Integer, Decimal, Date only, Date & time, Boolean, Email, Phone, Address, User Reference | yes |
| picklist (options) | Picklist | yes |
| picklist (source) | Picklist from a data page | deferred to the view |
| data-ref | Data Reference | yes |
| embedded | Embedded Data | case types only |
| case-ref | Case Reference | case types only |
| attachment | Attachment (category) | case types only |
| query | Query | deferred (needs its data page) |

## Examples
- `examples/simple.yaml`: one application, one case type, a stored and an embedded object, three personas.
- `examples/medium.yaml`: an enterprise layer plus an implementation app, a child case, a REST integration, a savable data page and a configuration set.
