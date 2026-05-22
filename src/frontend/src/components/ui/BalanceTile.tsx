import type { ReactNode } from "react";
import { cn } from "../../lib/utils";

interface BalanceTileProps {
  label: string;
  amount: string;
  description?: string;
  action?: ReactNode;
  highlight?: boolean;
  className?: string;
  "data-ocid"?: string;
}

export default function BalanceTile({
  label,
  amount,
  description,
  action,
  highlight,
  className,
  "data-ocid": dataOcid,
}: BalanceTileProps) {
  return (
    <div
      className={cn(
        "rounded-lg p-5 border flex flex-col gap-3",
        highlight ? "bg-primary/5 border-primary/30" : "bg-card border-border",
        className,
      )}
      data-ocid={dataOcid}
    >
      <div>
        <p className="text-muted-foreground text-xs font-medium uppercase tracking-wide mb-1">
          {label}
        </p>
        <p
          className={cn(
            "font-display font-bold text-3xl leading-none",
            highlight ? "text-primary" : "text-foreground",
          )}
        >
          {amount}
        </p>
        {description && (
          <p className="text-muted-foreground text-xs mt-1">{description}</p>
        )}
      </div>
      {action && <div>{action}</div>}
    </div>
  );
}
