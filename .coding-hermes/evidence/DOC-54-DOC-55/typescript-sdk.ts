import { serve } from "@hono/node-server";
import { Hono } from "hono";
import { createH3Router } from "@get-h3/h3-harness-sdk";
import type { Harness, Decision, ProcessRequest } from "@get-h3/h3-harness-sdk";


const echo: Harness = {
  async onProcess(req: ProcessRequest): Promise<Decision> {
    const message = req.message.content.toLowerCase().trim();
    const partial = message.includes("do not finish") || message.includes("start a thought") || message.endsWith("...");
    return {
      decision: "text",
      decision_id: crypto.randomUUID(),
      text: { content: `Echo: ${req.message.content}`, finished: !partial },
    };
  },

  async onResult(_req): Promise<Decision> {
    return {
      decision: "end",
      decision_id: crypto.randomUUID(),
      end: { reason: "task_complete" },
    };
  },

  health() {
    return {
      status: "ok",
      version: "1.0.0",
      transport: "rest",
      protocol_version: "1.0",
      capabilities: ["text", "end"],
    };
  },
};


const app = new Hono();
app.route("/", createH3Router(echo));
serve({ fetch: app.fetch, port: 9191 });