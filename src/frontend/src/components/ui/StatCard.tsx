import type { ReactNode } from "react";
import { cn } from "../../lib/utils";

interface StatCardProps {
  label: string;
  value: string;
  subValue?: string;
  icon?: ReactNode;
  trend?: "up" | "down" | "neutral";
  className?: string;
  "data-ocid"?: string;
}

export default function StatCard({
  label,
  value,
  subValue,
  icon,
  trend,
  className,
  "data-ocid": dataOcid,
}: StatCardProps) {
  return (
    <div
      className={cn("stat-tile flex flex-col gap-2", className)}
      data-ocid={dataOcid}
    >
      <div className="flex items-center justify-between">
        <p className="text-muted-foreground text-xs font-medium uppercase tracking-wide">
          {label}
        </p>
        {icon && <span className="text-primary opacity-70">{icon}</span>}
      </div>
      <p className="font-display font-bold text-2xl text-foreground leading-none">
        {value}
      </p>
      {subValue && (
        <p
          className={cn(
            "text-xs",
            trend === "up"
              ? "text-green-400"
              : trend === "down"
                ? "text-red-400"
                : "text-muted-foreground",
          )}
        >
          {subValue}
        </p>
      )}
    </div>
  );
}
