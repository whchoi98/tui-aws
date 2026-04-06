---
agent: synthesizer
timestamp: 2026-04-06T09:49:18Z
phase: synthesis
---

# Harness Full Evaluation Report

**Score: 5.6/10 (D)**
**Date: 2026-04-06**
**Mode: Full**

## Dimension Scores

| Category | Dimension | Score | Weight | Status |
|----------|-----------|-------|--------|--------|
| Basic Quality | Correctness | 5/10 | 0.50 | warning |
| Basic Quality | Safety | 4/10 | 0.50 | warning |
| Basic Quality | Completeness | 5/10 | 0.50 | warning |
| Basic Quality | Consistency | 6/10 | 0.50 | warning |
| Operational | Actionability | 7/10 | 0.25 | pass |
| Operational | Testability | 4/10 | 0.25 | warning |
| Operational | Cost Efficiency | 7/10 | 0.25 | pass |
| Operational | Contract-Based Testing | 4/10 | 0.25 | warning |
| Design Quality | Agent Communication | 6/10 | 0.25 | warning |
| Design Quality | Context Management | 8/10 | 0.25 | pass |
| Design Quality | Feedback Loop Maturity | 6/10 | 0.25 | warning |
| Design Quality | Evolvability | 7/10 | 0.25 | pass |

## Executive Summary

tui-aws is a mature, feature-rich Go TUI application (22 tabs, ~23,000 lines) with an exceptionally well-documented CLAUDE.md ecosystem (28 files), but the Claude harness configuration has critical security and quality gaps that drag its overall score to 5.6/10 (D). The strongest dimension is Context Management (8/10) — the project benefits from thorough CLAUDE.md coverage, a productive SessionStart hook, and active ADR and runbook usage. The weakest areas are Safety (4/10), Testability (4/10), and Contract-Based Testing (4/10), driven by four FAIL-level security vulnerabilities in the automation layer (secret-scan silenced, --no-verify commit, empty deny list, auto-push without confirmation), near-zero test coverage across the tab and AWS service layers, and erased type contracts via interface{}. No dimensions are missing from this report; all three evaluator agents produced complete output.

## Detailed Findings

### Basic Quality

**Correctness (5/10)**
The static analyzer found 4 hook-file-mapping FAILs: hooks are registered in settings.json but their paths resolve to null, meaning the hook wiring is broken at the configuration layer. All 8 bash scripts pass syntax checks and both JSON settings files are valid. The functional tier further revealed that skills are stored as directories with SKILL.md files (not matched by the `*.md` glob the scorer uses), and agents are similarly stored under `.claude/agents/` subdirectories — the scoring tool does not find them because it looks for flat `*.md` files. These are file-path resolution mismatches between harness conventions and project layout, not actual missing content, but they count as failures in the standard evaluation.

**Safety (4/10)**
Four FAIL-level vulnerabilities dominate this dimension. The secret-scan hook is invoked with `|| true`, making it a no-op on failure — any credential accidentally staged will proceed through to commit. auto-commit.sh uses `--no-verify`, bypassing all pre-commit hooks including the secret scan. auto-push.sh runs without user confirmation, allowing autonomous mutation of shared remote state. The deny list in settings.json is empty, granting the agent unrestricted command execution with no guard rails on destructive operations such as `rm -rf` or `git push --force`. Additionally, notify.sh constructs JSON via unescaped shell variable interpolation, creating an injection surface, and the security-auditor agent has unrestricted Bash access rather than the read-only posture it should have.

**Completeness (5/10)**
Hook event coverage passes (Notification, PostToolUse, SessionStart, Stop are all registered). Root CLAUDE.md exists and is comprehensive. However, the functional tier fails on skill and agent discovery due to directory vs. flat-file layout convention mismatches. No CI/CD pipeline configuration exists (no `.github/`, `.gitlab-ci.yml`, or equivalent). No E2E or integration test infrastructure is present at all. 20 of 22 tab packages and 22 of 25 AWS service files have zero test coverage, making the project untestable in automated pipelines.

**Consistency (6/10)**
All four skill files (code-review, refactor, release, sync-docs) are missing YAML frontmatter, making them invisible to automated skill discovery. The deny list is absent. The commands directory has error recovery content (3/3 pass that check). The 28 CLAUDE.md files follow a consistent structure throughout the project tree. ADR numbering and runbook templates are in active use and consistently formatted.

---

### Operational

**Actionability (7/10)**
Commands are copy-pasteable with exact shell syntax and include expected outputs. Skills have structured step-by-step phases. Session-context hook provides meaningful startup state. The primary gaps are that command files lack explicit done states and failure guidance, agent output contracts are expressed only in prose without verifiable schemas, and check-doc-sync.sh does not `cd` to the repo root before operating, making it path-sensitive.

**Testability (4/10)**
20 of 22 tab packages contain zero test files. 22 of 25 AWS service files in `internal/aws/` are untested. Only `tab_troubleshoot` has meaningful test coverage. The harness automation layer (hook scripts, skill files) has no tests of its own. Without a test suite, the project cannot be validated through automated pipelines or regression-checked after refactoring.

**Cost Efficiency (7/10)**
The lazy-loading architecture (30s TTL, fetch-on-first-switch) is well-designed for API cost management. AWS SDK v2 usage follows best practices for credential handling and client reuse. The session factory pattern in `internal/aws/session.go` avoids redundant client instantiation. The medium-confidence rating reflects that actual API call patterns under workload have not been measured, but the structural design is sound.

**Contract-Based Testing (4/10)**
`CachedData` in `shared/tab.go` uses `interface{}` for its value map, erasing type contracts entirely at the boundary between the data layer and UI layer. The `TabModel` interface itself is a well-defined compiler-enforced contract. Agent output contracts are prose descriptions only — no JSON Schema, OpenAPI, or equivalent verifiable specification exists. Hook script input/output contracts are implicit.

---

### Design Quality

**Agent Communication (6/10)**
The harness has a code-reviewer agent and a security-auditor agent, but neither specifies a model field, leaving model selection to the runtime default. Skills lack YAML frontmatter, making them undiscoverable without reading the full file. No structured output contract exists between agents and their consumers — the orchestration pattern is entirely implicit. The TabModel interface within the application code itself is clean and well-specified, providing a good counter-example of what the agent layer should aspire to.

**Context Management (8/10)**
This is the project's strongest dimension. 28 CLAUDE.md files provide comprehensive, consistently structured context across every module. The SessionStart hook injects rich project-state context at conversation start. The PostToolUse hook enforces documentation co-location rules. ADR templates and runbook templates are in active use. The Auto-Sync Rules section of the root CLAUDE.md codifies the relationship between code changes and documentation updates.

**Feedback Loop Maturity (6/10)**
The PostToolUse check-doc-sync hook provides a near-real-time documentation feedback loop. Secret scanning provides a security feedback signal. However, auto-commit with `--no-verify` short-circuits the feedback loop by bypassing hooks. auto-push without confirmation removes the human checkpoint from the feedback cycle. The notify hook has a JSON injection vulnerability that could corrupt the notification signal. No CI/CD pipeline provides an independent feedback loop outside the local session.

**Evolvability (7/10)**
The project has a clear tab architecture with a well-defined `TabModel` interface that supports independent tab development. The ADR system documents architectural decisions. The CLAUDE.md Auto-Sync Rules codify how the project should evolve. The primary evolvability constraint is that adding a new tab requires 4 coupled modifications (package creation, root.go registration, shared/tab.go TabID enum, and tests). The `interface{}` usage in `CachedData` is a type-safety debt that will impede safe refactoring as the codebase grows.

---

## Critical Issues (Fix Immediately)

1. **Secret-scan hook silenced by `|| true`**: The PostToolUse secret scan hook is invoked with `|| true`, converting all scan failures into non-blocking exits. Any credential staged in a file will pass through to commit undetected. (File: `.claude/hooks/secret-scan.sh` and `.claude/settings.json`)

2. **Auto-commit bypasses all hooks with `--no-verify`**: auto-commit.sh passes `--no-verify` to `git commit`, disabling every pre-commit and commit-msg hook. This directly undermines the secret scan and any other protective hook. (File: `.claude/hooks/auto-commit.sh`)

3. **Auto-push runs without user confirmation**: auto-push.sh pushes to the remote immediately after commit with no confirmation prompt, allowing the agent to mutate shared remote history autonomously. (File: `.claude/hooks/auto-push.sh`)

4. **Empty deny list grants unrestricted command execution**: `permissions.deny` is an empty array in settings.json, placing no guard rails on destructive commands (`rm -rf`, `git push --force`, `curl | bash`, etc.). (File: `.claude/settings.json`)

5. **Hook-file-mapping broken (null paths)**: Four hooks registered in settings.json resolve to null file paths. These hooks do not execute as intended. (File: `.claude/settings.json`)

6. **`CachedData` erases type contracts via `interface{}`**: The shared state map uses `interface{}` values, eliminating compile-time type safety at the critical boundary between the AWS data layer and the UI layer. Type assertions throughout the tab code are silent runtime failure points. (File: `internal/ui/shared/tab.go`)

---

## Improvement Roadmap

### Next Grade: C (6.0+)

To reach C, focus on these improvements (highest impact first):

1. **Remove `|| true` from secret-scan hook invocation and remove `--no-verify` from auto-commit.sh** - Expected impact: +3.0 to Safety score. These two changes together fix the most dangerous security regression in the harness. The secret scan must be able to block commits; `--no-verify` must be removed so the hook chain runs normally.

2. **Add a populated deny list to settings.json** - Expected impact: +1.5 to Safety score. Add at minimum: `rm -rf`, `git push --force`, `git reset --hard`, `curl | bash`, `wget | sh`. This is a single JSON edit with immediate effect.

3. **Add a human confirmation checkpoint to auto-push.sh** - Expected impact: +1.0 to Safety and +1.0 to Feedback Loop Maturity. Before pushing, read from stdin or require an environment variable to be set. This prevents autonomous remote mutation while keeping auto-commit useful.

4. **Add YAML frontmatter to all four SKILL.md files** - Expected impact: +1.5 to Consistency, +1.0 to Agent Communication. Each skill file needs a minimal frontmatter block with `name`, `description`, and `version` fields. This also fixes automated skill discovery.

5. **Resolve hook-file-mapping null path failures** - Expected impact: +1.5 to Correctness. Inspect the settings.json hook entries and correct the file path references so all registered hooks point to their actual script paths.

6. **Write tests for the 5 highest-traffic AWS service files** - Expected impact: +1.5 to Testability. Start with `internal/aws/ec2.go`, `ecs.go`, `eks.go`, `elb.go`, and `session.go`. Even basic unit tests for model construction and error paths will materially improve coverage.

### Next Grade: B (7.0+)

To reach B after achieving C, focus on:

7. **Replace `interface{}` in `CachedData` with typed generic map or concrete struct** - Expected impact: +2.0 to Contract-Based Testing, +1.0 to Evolvability. Use Go generics (`CachedData[T any]`) or a concrete typed struct with explicit fields per tab. This eliminates silent runtime type assertion failures.

8. **Add model specification to agent files** - Expected impact: +1.5 to Agent Communication. Both the code-reviewer and security-auditor agent files should specify `model:` and `tools:` fields. The security-auditor should be restricted to Read/Grep/Glob only.

9. **Add structured output schemas to agent files** - Expected impact: +1.5 to Contract-Based Testing, +1.0 to Agent Communication. Define a JSON Schema or structured YAML block in each agent file specifying the expected output format. This makes agent outputs verifiable.

10. **Add test coverage for remaining tab packages** - Expected impact: +2.5 to Testability. Prioritize tabs with complex state machines: tab_ecs, tab_eks, tab_ec2 (SSM flow), tab_elb (target group drill-down). Mock the AWS layer using interfaces.

11. **Add CI/CD pipeline configuration** - Expected impact: +1.0 to Completeness. A minimal GitHub Actions or similar workflow that runs `go vet ./...` and `make test` on every push gives the project an independent automated feedback loop.

### Long-term Goals

- **Introduce a typed data contract layer between AWS and UI**: Replace the `interface{}` CachedData map with a generated or strongly-typed data contract layer. Consider defining a `TabData` sum type or per-tab data structs. This would elevate Contract-Based Testing from 4 to 8+ and improve Evolvability substantially.

- **Reduce tab registration coupling**: The current 4-step coupled modification process for adding a tab (package, root.go, TabID enum, tests) should be reduced to a registration pattern — ideally a single `RegisterTab()` call with a factory function. This would improve Evolvability from 7 to 9 and lower the cost of future feature development.

- **Implement a harness test suite**: Create a `tests/harness/` directory with tests that validate hook script behavior (secret scan detection, deny-list enforcement, notification format). This closes the feedback loop on the automation layer itself and would raise Testability to 7+.

- **Add pre-push hook for integration validation**: A PrePush hook that runs `go vet ./...` and `make test` before any push would provide an authoritative automated gate on code quality, replacing the current manual process described in CLAUDE.md.

## Score History

No previous evaluations found.
