import { createHmac, randomInt, randomUUID } from "node:crypto";
import mongoose from "mongoose";
import nodemailer from "nodemailer";
import { env } from "../config/env.js";
import { User } from "../models/User.js";
import { ApiError } from "../utils/apiError.js";
import { startSession } from "./auth.service.js";

type Purpose = "signUp" | "forgotPassword";
const Challenge = mongoose.model("Challenge", new mongoose.Schema({
  _id: String,
  nonce: String,
  digest: String,
  name: String,
  passwordHash: String,
  attempts: Number,
  expires: { type: Date, expires: 0 },
}));
const invalid = () => new ApiError(400, "Invalid or expired code");
const digest = (nonce: string, code: string) =>
  createHmac("sha256", env.jwtSecret).update(nonce + ":" + code).digest("hex");

async function deliver(email: string, purpose: Purpose, code: string) {
  if (process.env.NODE_ENV === "development" && process.env.OTP_DELIVERY === "console") {
    console.log("Local verification code:", code);
    return;
  }
  const { SMTP_HOST, SMTP_PORT, SMTP_USER, SMTP_PASS, MAIL_FROM } = process.env;
  if (!SMTP_HOST || !MAIL_FROM) throw new ApiError(503, "Email delivery is not configured");
  const port = Number(SMTP_PORT || 587);
  const mail = nodemailer.createTransport({
    host: SMTP_HOST, port, secure: port === 465, requireTLS: true,
    auth: SMTP_USER ? { user: SMTP_USER, pass: SMTP_PASS } : undefined,
    connectionTimeout: 10000, socketTimeout: 15000,
  });
  await mail.sendMail({
    from: MAIL_FROM, to: email,
    subject: purpose === "signUp" ? "Verify your Civic Connect email" : "Reset your Civic Connect password",
    text: "Your code is " + code + ". It expires in 10 minutes. Never share this code.",
  });
}

export async function issue(email: string, purpose: Purpose, signup?: {name: string; password: string}) {
  const _id = purpose + ":" + email;
  const account = await User.exists({ email });
  if (purpose === "forgotPassword" && !account) return;
  if (purpose === "signUp" && account) throw new ApiError(409, "Email already registered");
  const nonce = randomUUID();
  const code = String(randomInt(1000000)).padStart(6, "0");
  const fields = {
    nonce, digest: digest(nonce, code), attempts: 5,
    expires: new Date(Date.now() + 600000),
    ...(signup && { name: signup.name, passwordHash: await User.hashPassword(signup.password) }),
  };
  const resend = purpose === "signUp" && !signup;
  const result = await Challenge.updateOne(
    resend ? { _id, expires: { $gt: new Date() } } : { _id },
    { $set: fields }, { upsert: !resend },
  );
  if (resend && !result.matchedCount) throw invalid();
  try {
    await deliver(email, purpose, code);
  } catch {
    await Challenge.deleteOne({ _id, nonce });
    throw new ApiError(503, "Unable to send code. Check email delivery settings.");
  }
}

export async function verify(email: string, purpose: Purpose, code: string, newPassword?: string) {
  const _id = purpose + ":" + email;
  const active = { _id, expires: { $gt: new Date() }, attempts: { $gt: 0 } };
  const current = await Challenge.findOne(active);
  if (!current?.nonce) throw invalid();
  const match = { ...active, nonce: current.nonce, digest: digest(current.nonce, code) };
  // Reset verification previews the code. Only the final write consumes it.
  const preview = purpose === "forgotPassword" && !newPassword;
  const record = preview ? await Challenge.findOne(match) : await Challenge.findOneAndDelete(match);
  if (!record) {
    await Challenge.updateOne({ ...active, nonce: current.nonce }, { $inc: { attempts: -1 } });
    throw invalid();
  }
  if (preview) return;
  if (purpose === "signUp") {
    const user = await User.create({ email, name: record.name, passwordHash: record.passwordHash });
    return startSession(user);
  }
  await User.updateOne({ email }, { passwordHash: await User.hashPassword(newPassword!), sessions: [] });
}
