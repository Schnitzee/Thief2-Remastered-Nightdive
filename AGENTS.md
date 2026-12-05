# Thief II Remastered compatibility

- Use `F:\Thief2-Remastered-Compatibility` for source, tools, references, generated files, test profiles, backups, and documentation.
- Deploy only to `F:\Steam\steamapps\common\Thief The Dark Project Remastered\fms\Thief2`. Treat both installed games outside that campaign and the standard Saved Games profile as read-only. Use a workspace profile for runtime testing.
- Preserve the original mission databases, objective logic, difficulty, and AI routes. Prefer campaign-local DML and the remaster's Squirrel API. Reuse native behavior and retain compatible graphics enhancements. Keep third-party and original game files out of Git.
- Back up affected campaign files before deployment. Keep each deployment and rollback reproducible, and record runtime evidence separately from static checks.
- Finish Running Interference first. Verify the birdcall, Basso's route, the Jenivere sequence, the escort, and legitimate objective completion. Then work through all 15 missions in campaign order.
- Maintain `HANDOFF.md`, `EXPERIMENTS.md`, and `COMPATIBILITY.md` as the work progresses. Record implementation provenance and distinguish documented, inferred, and observed behavior.
