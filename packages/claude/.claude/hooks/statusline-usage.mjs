#!/usr/bin/env node
// Statusline wrapper: saves Claude Code's rate_limits to the cache the herdr agent-usage mod reads
// (~/.claude/statusline/.usage-cache.json), then hands the same stdin to ccstatusline.
import { spawn } from "node:child_process";
import { mkdirSync, renameSync, writeFileSync } from "node:fs";
import { homedir } from "node:os";
import { join } from "node:path";

const chunks = [];
for await (const c of process.stdin) chunks.push(c);
const input = Buffer.concat(chunks);

try {
  const rl = JSON.parse(input).rate_limits;
  const week = rl?.seven_day;
  // rate_limits appears only after the session's first API response; keep the last cache till then.
  if (Number.isFinite(week?.used_percentage)) {
    const ms = (s) => (Number.isFinite(s) ? s * 1000 : null); // resets_at is epoch seconds
    const five = rl.five_hour;
    const cache = {
      sevenDay: week.used_percentage,
      sevenDayResets: ms(week.resets_at),
      ...(Number.isFinite(five?.used_percentage) && { fiveHour: five.used_percentage, fiveHourResets: ms(five.resets_at) }),
    };
    const dir = join(homedir(), ".claude", "statusline");
    mkdirSync(dir, { recursive: true });
    const file = join(dir, ".usage-cache.json");
    writeFileSync(`${file}.${process.pid}`, JSON.stringify(cache));
    renameSync(`${file}.${process.pid}`, file); // atomic: the mod never reads half a file
  }
} catch (e) {
  process.stderr.write(`statusline-usage: cache not written: ${e.message}\n`);
}

const child = spawn("ccstatusline", { stdio: ["pipe", "inherit", "inherit"] });
child.on("error", (e) => { process.stderr.write(`statusline-usage: ccstatusline failed: ${e.message}\n`); process.exit(1); });
child.on("exit", (code) => process.exit(code ?? 0));
child.stdin.end(input);
