import { Link } from "@tanstack/react-router";
import { BanIcon } from "lucide-react";
import { Button } from "./ui/button";

interface SuspensionNoticeProps {
  feature?: string;
  suspensionReason?: string;
}

/**
 * Shown in place of page content when a user is suspended.
 * Explains they can't use the feature and links to the appeal flow.
 * Optionally displays the admin-provided suspension reason.
 */
export default function SuspensionNotice({
  feature = "this feature",
  suspensionReason,
}: SuspensionNoticeProps) {
  return (
    <div
      className="flex flex-col items-center justify-center min-h-[60vh] px-4 text-center"
      data-ocid="suspension.notice"
    >
      <div className="w-16 h-16 rounded-2xl bg-destructive/10 flex items-center justify-center mb-6">
        <BanIcon className="w-8 h-8 text-destructive" />
      </div>
      <h2 className="font-display font-bold text-2xl text-foreground mb-2">
        Account Suspended
      </h2>
      <p className="text-muted-foreground max-w-sm mb-4">
        Your account has been suspended. You cannot access {feature} until your
        account is restored.
      </p>

      {suspensionReason && (
        <div
          className="bg-destructive/10 border border-destructive/25 rounded-xl px-5 py-4 mb-6 max-w-sm text-left"
          data-ocid="suspension.reason"
        >
          <p className="text-xs font-semibold uppercase tracking-wide text-destructive mb-1">
            Reason
          </p>
          <p className="text-sm text-foreground leading-relaxed">
            {suspensionReason}
          </p>
        </div>
      )}

      {!suspensionReason && <div className="mb-6" />}

      <div className="flex flex-col sm:flex-row items-center gap-3">
        <Link to="/">
          <Button
            variant="outline"
            className="font-semibold"
            data-ocid="suspension.home.button"
          >
            Go to Home
          </Button>
        </Link>
      </div>
    </div>
  );
}
