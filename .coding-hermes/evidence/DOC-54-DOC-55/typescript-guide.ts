import { serve } from "@hono/node-server";
import { Hono } from "hono";
import { createH3Router } from "@get-h3/h3-harness-sdk";
import type { Harness, Decision } from "@get-h3/h3-harness-sdk";

const echo: Harness = {
  async onProcess(req) { const m = req.message.content.toLowerCase().trim(); return { decision: "text", decision_id: crypto.randomUUID(), text: { content: `Echo: ${req.message.content}`, finished: !(m.includes("do not finish") || m.includes("start a thought") || m.endsWith("...")) } }; },
  async onResult(_req) { return { decision: "end", decision_id: crypto.randomUUID(), end: { reason: "task_complete" } }; },
  health() { return { status: "ok", version: "1.0.0", transport: "rest", protocol_version: "1.0", capabilities: ["text", "end"] }; }
};
const app = new Hono(); app.route("/", createH3Router(echo)); serve({ fetch: app.fetch, port: 9191 });