export function isMissingAuthUserError(error: unknown): boolean {
  return (
    error instanceof Error &&
    error.name === "AuthApiError" &&
    "code" in error &&
    error.code === "user_not_found"
  );
}
