import { Router } from "express";
import { body, validationResult } from "express-validator";
import { requireAuth } from "../middleware/auth.js";
import * as authService from "../services/auth.service.js";
import { ApiError } from "../utils/apiError.js";

export const authRouter = Router();

function validateRequest(req: Parameters<typeof validationResult>[0]) {
  const errors = validationResult(req);
  if (!errors.isEmpty()) {
    throw new ApiError(400, "Validation failed", errors.array());
  }
}

authRouter.post(
  "/register",
  body("name").trim().isLength({ min: 2, max: 120 }),
  body("email").isEmail().normalizeEmail(),
  body("password").isLength({ min: 8 }).withMessage("Password must be at least 8 characters"),
  body("phone").optional().trim().isLength({ max: 20 }),
  async (req, res, next) => {
    try {
      validateRequest(req);
      const data = await authService.registerUser({
        name: req.body.name,
        email: req.body.email,
        password: req.body.password,
        phone: req.body.phone,
      });
      res.status(201).json({ success: true, data });
    } catch (e) {
      next(e);
    }
  },
);

authRouter.post(
  "/login",
  body("email").isEmail().normalizeEmail(),
  body("password").notEmpty(),
  async (req, res, next) => {
    try {
      validateRequest(req);
      const data = await authService.loginUser({
        email: req.body.email,
        password: req.body.password,
      });
      res.json({ success: true, data });
    } catch (e) {
      next(e);
    }
  },
);

authRouter.get("/me", requireAuth, async (req, res, next) => {
  try {
    const data = await authService.getMe(req.userId!);
    res.json({ success: true, data });
  } catch (e) {
    next(e);
  }
});