import bcrypt from "bcryptjs";
import { User, toPublicUser, type UserDocument } from "../models/User.js";
import { signToken } from "../middleware/auth.js";
import { ApiError } from "../utils/apiError.js";

export interface RegisterInput {
  name: string;
  email: string;
  password: string;
  phone?: string;
}

export interface LoginInput {
  email: string;
  password: string;
}

function authResponse(user: UserDocument) {
  const token = signToken({ sub: String(user._id), role: user.role });
  return {
    token,
    user: toPublicUser(user),
  };
}

export async function registerUser(input: RegisterInput) {
  const existing = await User.findOne({ email: input.email.toLowerCase() });
  if (existing) {
    throw new ApiError(409, "An account with this email already exists");
  }

  const passwordHash = await User.hashPassword(input.password);
  const user = await User.create({
    name: input.name,
    email: input.email.toLowerCase(),
    phone: input.phone,
    passwordHash,
    role: "citizen",
    assuranceTier: "demo",
  });

  return authResponse(user);
}

export async function loginUser(input: LoginInput) {
  const user = await User.findOne({ email: input.email.toLowerCase() }).select(
    "+passwordHash",
  );
  if (!user) {
    throw new ApiError(401, "Invalid email or password");
  }
  if (user.status !== "active") {
    throw new ApiError(403, "Account is suspended");
  }

  const valid = await bcrypt.compare(input.password, user.passwordHash);
  if (!valid) {
    throw new ApiError(401, "Invalid email or password");
  }

  return authResponse(user);
}

export async function getMe(userId: string) {
  const user = await User.findById(userId);
  if (!user) {
    throw new ApiError(404, "User not found");
  }
  return toPublicUser(user);
}