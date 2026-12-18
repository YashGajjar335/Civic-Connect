import type { NextFunction, Request, Response } from "express";
import jwt from "jsonwebtoken";
import { env } from "../config/env.js";
import { User, type UserRole } from "../models/User.js";
import { ApiError } from "../utils/apiError.js";

export interface AuthPayload {
  sid: string;
  sub: string;
  role: UserRole;
}

declare global {
  namespace Express {
    interface Request {
      sessionId?: string;
      userId?: string;
      userRole?: UserRole;
    }
  }
}

export function signToken(payload: AuthPayload): string {
  return jwt.sign(payload, env.jwtSecret, {
    expiresIn: env.jwtExpiresIn as jwt.SignOptions["expiresIn"],
  });
}

export async function requireAuth(
  req: Request,
  _res: Response,
  next: NextFunction,
): Promise<void> {
  try {
    const header = req.headers.authorization;
    if (!header?.startsWith("Bearer ")) {
      throw new ApiError(401, "Authentication required");
    }

    const token = header.slice(7);
    let decoded: AuthPayload;
    try {
      decoded = jwt.verify(token, env.jwtSecret, { algorithms: ["HS256"] }) as AuthPayload;
    } catch {
      throw new ApiError(401, "Invalid or expired token");
    }

    const user = await User.findOne({ _id: decoded.sub, sessions: decoded.sid }).select("_id role status");
    if (!decoded.sid || !user || user.status !== "active") {
      throw new ApiError(401, "Account not found or inactive");
    }

    req.sessionId = decoded.sid;
    req.userId = String(user._id);
    req.userRole = user.role;
    next();
  } catch (err) {
    next(err);
  }
}