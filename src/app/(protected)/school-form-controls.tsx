"use client";

import { useFormStatus } from "react-dom";
import type { AuthFormState } from "@/app/auth-actions";

export function SchoolFormMessage({ state }: { state: AuthFormState }) {
  if (state.error) {
    return (
      <p className="form-message form-message-error" role="alert">
        {state.error}
      </p>
    );
  }

  if (state.success) {
    return (
      <p className="form-message form-message-success" role="status">
        {state.success}
      </p>
    );
  }

  return null;
}

export function SchoolFormSubmitButton({
  pendingLabel,
  children,
  disabled = false,
}: {
  pendingLabel: string;
  children: string;
  disabled?: boolean;
}) {
  const { pending } = useFormStatus();

  return (
    <button className="auth-submit" disabled={pending || disabled} type="submit">
      {pending ? pendingLabel : children}
    </button>
  );
}
