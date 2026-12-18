import test from "node:test";
import assert from "node:assert/strict";
import { randomBytes } from "node:crypto";
import { MongoMemoryServer } from "mongodb-memory-server-core";
import express from "express";
import mongoose from "mongoose";

test("signup, verification, logout, login, reset and revocation", async t => {
  const db = await MongoMemoryServer.create({ binary: { version: "8.0.12" } });
  t.after(async () => { await mongoose.disconnect(); await db.stop(); });
  Object.assign(process.env, {
    MONGODB_URI: db.getUri(), JWT_SECRET: randomBytes(32).toString("hex"),
    NODE_ENV: "development", OTP_DELIVERY: "console",
  });
  await mongoose.connect(process.env.MONGODB_URI);
  const { authRouter } = await import("../dist/routes/auth.routes.js");
  const { errorHandler } = await import("../dist/middleware/errorHandler.js");
  const app = express();
  app.use(express.json(), authRouter, errorHandler);
  const server = app.listen(0, "127.0.0.1");
  t.after(() => server.close());
  await new Promise(resolve => server.once("listening", resolve));
  let code;
  t.mock.method(console, "log", (label, value) => {
    if (label === "Local verification code:") code = value;
  });
  const email = "resident@example.org";
  const password = "Sample!123";
  const newPassword = "Other!123";
  async function call(path, body, status = 200, token = "") {
    const response = await fetch("http://127.0.0.1:" + server.address().port + "/" + path, {
      method: body ? "POST" : "GET",
      headers: { "content-type": "application/json", authorization: "Bearer " + token },
      body: body && JSON.stringify({ email, ...body }),
    });
    const result = await response.json();
    assert.equal(response.status, status, path + " " + (result.error ?? ""));
    return result.data;
  }
  await call("register", {name: "Asha", password: "short"}, 400);
  assert.ok(!(await call("register", {name: "Asha", password})).token);
  await call("login", {password}, 401);
  const purpose = "signUp";
  await call("resend-otp", {purpose});
  await call("verify-otp", {purpose, otp: code === "000000" ? "000001" : "000000"}, 400);
  const {token, user} = await call("verify-otp", {purpose, otp: code});
  assert.equal(user.email, email);
  assert.equal(user.passwordHash, undefined);
  await call("verify-otp", {purpose, otp: code}, 400);
  assert.equal((await call("me", null, 200, token)).name, "Asha");
  await call("logout", {}, 200, token);
  await call("me", null, 401, token);
  await call("register", {name: "Asha", password}, 409);
  const session = await call("login", {password});
  await call("forgot-password", {});
  await call("verify-otp", {purpose: "forgotPassword", otp: code});
  await call("reset-password", {otp: code, newPassword});
  await call("reset-password", {otp: code, newPassword}, 400);
  await call("me", null, 401, session.token);
  await call("login", {password}, 401);
  await call("login", {password: newPassword});
  await call("forgot-password", {});
  const wrong = code === "000001" ? "000002" : "000001";
  for (let i = 0; i < 5; i++) {
    await call("verify-otp", {purpose: "forgotPassword", otp: wrong}, 400);
  }
  await call("reset-password", {otp: code, newPassword: password}, 400);
  await call("forgot-password", {}, 429);
});
