import { cn } from "../../lib/utils";

type BadgeStatus =
  | "active"
  | "closing"
  | "closed"
  | "pendingReview"
  | "pending"
  | "approved"
  | "rejected"
  | "partiallyApproved"
  | "published"
  | "draft"
  | string;

interface StatusBadgeProps {
  status: BadgeStatus;
  label?: string;
  className?: string;
  dot?: boolean;
}

type StatusConfig = { classes: string; label: string };

function getStatusConfig(status: BadgeStatus): StatusConfig {
  switch (status) {
    case "active":
    case "published":
    case "approved":
      return {
        classes:
          "bg-emerald-500/15 text-emerald-400 px-2 py-1 rounded-md text-xs font-semibold",
        label:
          status === "published"
            ? "Published"
            : status === "approved"
              ? "Approved"
              : "Active",
      };
    case "closing":
    case "partiallyApproved":
      return {
        classes:
          "bg-amber-500/15 text-amber-400 px-2 py-1 rounded-md text-xs font-semibold",
        label: status === "closing" ? "Closing" : "Partial",
      };
    case "closed":
    case "draft":
    case "rejected":
      return {
        classes:
          "bg-muted/60 text-muted-foreground px-2 py-1 rounded-md text-xs font-semibold",
        label:
          status === "rejected"
            ? "Rejected"
            : status === "draft"
              ? "Draft"
              : "Closed",
      };
    case "pendingReview":
    case "pending":
      return {
        classes:
          "bg-blue-900/30 text-blue-400 px-2 py-1 rounded-md text-xs font-semibold",
        label: "Pending",
      };
    default:
      return {
        classes:
          "bg-muted/60 text-muted-foreground px-2 py-1 rounded-md text-xs font-semibold",
        label: status,
      };
  }
}

function getDotColor(status: BadgeStatus): string {
  switch (status) {
    case "active":
    case "published":
    case "approved":
      return "bg-green-400";
    case "closing":
    case "partiallyApproved":
    case "pendingReview":
      return "bg-amber-400";
    case "pending":
      return "bg-blue-400";
    case "rejected":
      return "bg-red-400";
    default:
      return "bg-muted-foreground";
  }
}

export default function StatusBadge({
  status,
  label,
  className,
  dot,
}: StatusBadgeProps) {
  const config = getStatusConfig(status);
  const displayLabel = label ?? config.label;

  return (
    <span
      className={cn(
        "inline-flex items-center gap-1.5",
        config.classes,
        className,
      )}
    >
      {dot && (
        <span className={cn("w-1.5 h-1.5 rounded-full", getDotColor(status))} />
      )}
      {displayLabel}
    </span>
  );
}
