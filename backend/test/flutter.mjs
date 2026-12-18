import { spawn } from "node:child_process";
import { once } from "node:events";
import { randomBytes } from "node:crypto";
import { mkdtempSync, writeFileSync, unlinkSync, rmdirSync, existsSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { MongoMemoryServer } from "mongodb-memory-server-core";
import express from "express";
import mongoose from "mongoose";

const dir = mkdtempSync(join(tmpdir(), "civic-auth-"));
const mailbox = join(dir, "otp");
const db = await MongoMemoryServer.create({ binary: { version: "8.0.12" } });
let server;
try {
  Object.assign(process.env, {
    MONGODB_URI: db.getUri(), JWT_SECRET: randomBytes(32).toString("hex"),
    NODE_ENV: "development", OTP_DELIVERY: "console",
  });
  await mongoose.connect(process.env.MONGODB_URI);
  const { authRouter } = await import("../dist/routes/auth.routes.js");
  const { errorHandler } = await import("../dist/middleware/errorHandler.js");
  const log = console.log;
  console.log = (label, ...args) => {
    if (label === "Local verification code:") writeFileSync(mailbox, args[0]);
    else log(label, ...args);
  };
  const app = express();
  app.use("/api/auth", express.json(), authRouter, errorHandler);
  server = app.listen(0, "127.0.0.1");
  await once(server, "listening");
  const url = "http://127.0.0.1:" + server.address().port + "/api";
  const child = spawn("flutter test --no-pub --dart-define=BASE_URL=" + url + " test/live_auth.dart -r expanded", {
    cwd: "../frontend", env: { ...process.env, TEST_MAILBOX: mailbox },
    shell: true, stdio: "inherit",
  });
  const [status] = await once(child, "exit");
  process.exitCode = status ?? 1;
} finally {
  server?.close();
  await mongoose.disconnect();
  await db.stop();
  if (existsSync(mailbox)) unlinkSync(mailbox);
  rmdirSync(dir);
}
