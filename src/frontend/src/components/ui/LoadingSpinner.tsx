import { cn } from "../../lib/utils";

interface LoadingSpinnerProps {
  fullPage?: boolean;
  size?: "sm" | "md" | "lg";
  className?: string;
}

export default function LoadingSpinner({
  fullPage,
  size = "md",
  className,
}: LoadingSpinnerProps) {
  const sizeClasses = {
    sm: "w-4 h-4 border-2",
    md: "w-8 h-8 border-2",
    lg: "w-12 h-12 border-3",
  };

  const spinner = (
    <div
      className={cn(
        "rounded-full border-border border-t-primary animate-spin",
        sizeClasses[size],
        className,
      )}
      role="status"
      aria-label="Loading"
    />
  );

  if (fullPage) {
    return (
      <div
        className="flex-1 flex items-center justify-center min-h-[400px]"
        data-ocid="loading_state"
      >
        {spinner}
      </div>
    );
  }

  return spinner;
}
