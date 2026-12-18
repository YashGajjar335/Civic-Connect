import { Router, type Request, type RequestHandler } from "express";
import { rateLimit } from "express-rate-limit";
import { body, validationResult } from "express-validator";
import { requireAuth } from "../middleware/auth.js";
import { login } from "../services/auth.service.js";
import { issue, verify } from "../services/challenge.js";
import { User, toPublicUser } from "../models/User.js";
import { ApiError } from "../utils/apiError.js";

export const authRouter = Router();
const message = { error: "Too many attempts. Try again later." };
authRouter.use(rateLimit({ windowMs: 60000, limit: 60, message }));
const sends = rateLimit({
  windowMs: 600000, limit: 5, message,
  skip: req => !validationResult(req).isEmpty(),
  keyGenerator: req => String(req.body?.email).trim().toLowerCase().slice(0, 254),
});
const email = body("email").isString().trim().isLength({ max: 254 }).isEmail().toLowerCase();
const purpose = body("purpose").isString().isIn(["signUp", "forgotPassword"]);
const otp = body("otp").isString().matches(/^\d{6}$/);
const password = (key: string) => body(key).isString().bail()
  .custom(value => value.length >= 8 && Buffer.byteLength(value) <= 72);
const strongPassword = (key: string) => password(key)
  .matches(/[A-Z]/).matches(/[a-z]/).matches(/[0-9]/).matches(/[^a-zA-Z0-9\s]/);

function handle(action: (req: Request) => Promise<unknown>): RequestHandler {
  return async (req, res, next) => {
    try {
      const [error] = validationResult(req).array({ onlyFirstError: true });
      if (error) {
        const field = error.type === "field" ? error.path : "";
        if (field === "password" || field === "newPassword") {
          throw new ApiError(400, "Use at least 8 characters with uppercase, lowercase, a number and a symbol (72 bytes maximum).");
        }
        throw new ApiError(400, field === "otp" ? "Enter a six-digit code" : "Check your " + field);
      }
      const data = await action(req);
      res.json({ success: true, data: data ?? {} });
    } catch (err) {
      next(err);
    }
  };
}

authRouter.post("/register", email, strongPassword("password"),
  body("name").isString().trim().isLength({ min: 2, max: 120 }), sends,
  handle(async ({ body: b }) => {
    await issue(b.email, "signUp", b);
    return { user: { email: b.email, name: b.name } };
  }));
authRouter.post("/login", email, password("password"),
  handle(({ body: b }) => login(b.email, b.password)));
authRouter.post("/forgot-password", email, sends,
  handle(({ body: b }) => issue(b.email, "forgotPassword")));
authRouter.post("/resend-otp", email, purpose, sends,
  handle(({ body: b }) => issue(b.email, b.purpose)));
authRouter.post("/verify-otp", email, purpose, otp,
  handle(({ body: b }) => verify(b.email, b.purpose, b.otp)));
authRouter.post("/reset-password", email, otp, strongPassword("newPassword"),
  handle(({ body: b }) => verify(b.email, "forgotPassword", b.otp, b.newPassword)));
authRouter.get("/me", requireAuth, handle(async req =>
  toPublicUser(await User.findById(req.userId).orFail())));
authRouter.post("/logout", requireAuth, handle(async req => {
  await User.updateOne({ _id: req.userId }, { $pull: { sessions: req.sessionId } });
}));
