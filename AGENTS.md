# Thief II Remastered compatibility

- Use `F:\Thief2-Remastered-Compatibility` for source, tools, references, generated files, test profiles, backups, and documentation.
- Deploy only to `F:\Steam\steamapps\common\Thief The Dark Project Remastered\fms\Thief2`. Treat both installed games outside that campaign and the standard Saved Games profile as read-only. Use a workspace profile for runtime testing.
- Take installation paths as tool parameters. Keep workspace paths relative to the repository in scripts and documentation commands.
- Preserve the original mission databases, objective logic, difficulty, and AI routes. Prefer campaign-local DML and the remaster's Squirrel API. Reuse native behavior and retain compatible graphics enhancements. Keep third-party and original game files out of Git.
- Back up affected campaign files before deployment. Keep each deployment and rollback reproducible, and record runtime evidence separately from static checks.
- Inventory the original script libraries and rank required behavior by shared use and progression impact. Reuse equivalent native classes and port missing or incompatible behavior in batches by library.
- Commit coherent, statically checked fixes promptly on `codex/development` and push short series. Mark drafts and record V1 static, V2 directed, V3 natural-input, or V4 end-to-end evidence. Batch the runtime checks and keep diagnostic payloads out of clean deployments.
- Use Running Interference's verified birdcall, Basso route, Jenivere sequence, escort, torch conversation, and Normal completion as regression cases. Validate all 15 missions in campaign order, including difficulty variants and save and load behavior.
- Maintain `HANDOFF.md`, `EXPERIMENTS.md`, and `COMPATIBILITY.md` as the work progresses. Record implementation provenance and distinguish documented, inferred, and observed behavior.
