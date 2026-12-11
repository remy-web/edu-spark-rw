import { z } from "zod";

export const schoolLevels = [
  "Primary 1", "Primary 2", "Primary 3", "Primary 4", "Primary 5", "Primary 6",
  "Secondary 1", "Secondary 2", "Secondary 3", "Secondary 4", "Secondary 5", "Secondary 6", "TVET", "TTC",
] as const;

export const schoolRegistrationSchema = z.object({
  name: z.string().trim().min(1, "Enter the school name").max(200),
  enrollments: z.array(z.object({
    level: z.enum(schoolLevels),
    count: z.number().int("Student counts must be whole numbers").min(0).max(2147483647),
  })).min(1, "Add at least one level").max(14).refine(
    rows => new Set(rows.map(row => row.level)).size === rows.length,
    "Each level can only be added once",
  ),
});