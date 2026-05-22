import { useNavigate } from "@tanstack/react-router";
import { ArrowRight, Cpu, Lock, ShieldCheck } from "lucide-react";
import { useEffect } from "react";
import { Button } from "../components/ui/button";
import { useAuth } from "../lib/auth";

function CircuitIcon({ className }: { className?: string }) {
  return (
    <svg
      viewBox="0 0 24 24"
      fill="none"
      xmlns="http://www.w3.org/2000/svg"
      className={className}
      aria-hidden="true"
    >
      <rect
        x="8"
        y="8"
        width="8"
        height="8"
        rx="1.5"
        stroke="currentColor"
        strokeWidth="1.5"
      />
      <line
        x1="12"
        y1="2"
        x2="12"
        y2="8"
        stroke="currentColor"
        strokeWidth="1.5"
        strokeLinecap="round"
      />
      <line
        x1="12"
        y1="16"
        x2="12"
        y2="22"
        stroke="currentColor"
        strokeWidth="1.5"
        strokeLinecap="round"
      />
      <line
        x1="2"
        y1="12"
        x2="8"
        y2="12"
        stroke="currentColor"
        strokeWidth="1.5"
        strokeLinecap="round"
      />
      <line
        x1="16"
        y1="12"
        x2="22"
        y2="12"
        stroke="currentColor"
        strokeWidth="1.5"
        strokeLinecap="round"
      />
      <circle cx="12" cy="2" r="1.5" fill="currentColor" />
      <circle cx="12" cy="22" r="1.5" fill="currentColor" />
      <circle cx="2" cy="12" r="1.5" fill="currentColor" />
      <circle cx="22" cy="12" r="1.5" fill="currentColor" />
    </svg>
  );
}

const FEATURES = [
  {
    icon: Cpu,
    text: "Manage product reviews, specs, and benchmarks",
  },
  {
    icon: ShieldCheck,
    text: "Secured by Internet Identity — no password needed",
  },
  {
    icon: Lock,
    text: "Admin-only access with role verification",
  },
];

export default function LoginPage() {
  const { isAuthenticated, isInitializing, login } = useAuth();
  const navigate = useNavigate();

  useEffect(() => {
    if (!isInitializing && isAuthenticated) {
      void navigate({ to: "/" });
    }
  }, [isAuthenticated, isInitializing, navigate]);

  return (
    <div
      className="flex-1 flex items-center justify-center px-6 py-16 relative overflow-hidden"
      data-ocid="login.page"
    >
      {/* Background glow */}
      <div className="absolute inset-0 pointer-events-none" aria-hidden="true">
        <div className="absolute top-1/3 left-1/2 -translate-x-1/2 -translate-y-1/2 w-[600px] h-[300px] bg-primary/6 rounded-full blur-3xl" />
      </div>

      <div className="relative max-w-sm w-full flex flex-col items-center gap-8">
        {/* Logo / Brand */}
        <div className="flex flex-col items-center gap-3 text-center">
          <div className="w-16 h-16 rounded-2xl bg-primary/10 border border-primary/20 flex items-center justify-center">
            <CircuitIcon className="w-8 h-8 text-primary" />
          </div>
          <div>
            <h1 className="font-mono font-bold text-2xl text-foreground tracking-tight">
              Tech<span className="text-primary">Crafter</span>
            </h1>
            <p className="text-muted-foreground text-sm mt-0.5">
              Professional hardware reviews for AI creators
            </p>
          </div>
        </div>

        {/* Sign-in card */}
        <div className="w-full bg-card border border-border rounded-xl p-6 flex flex-col gap-5">
          <div className="text-center">
            <h2 className="font-display font-semibold text-lg text-foreground">
              Access Admin Dashboard
            </h2>
            <p className="text-muted-foreground text-sm mt-1">
              Sign in to manage reviews, blog posts, and site content
            </p>
          </div>

          <Button
            size="lg"
            onClick={login}
            disabled={isInitializing}
            className="w-full font-semibold text-base"
            data-ocid="login.sign_in.primary_button"
          >
            {isInitializing ? (
              "Initializing…"
            ) : (
              <>
                Sign In with Internet Identity
                <ArrowRight className="w-4 h-4 ml-2" aria-hidden="true" />
              </>
            )}
          </Button>

          <p className="text-center text-muted-foreground text-xs">
            Don&apos;t have an identity?{" "}
            <a
              href="https://identity.ic0.app/"
              target="_blank"
              rel="noopener noreferrer"
              className="text-primary hover:underline"
            >
              Create one free
            </a>
          </p>
        </div>

        {/* Features */}
        <div className="w-full flex flex-col gap-3">
          {FEATURES.map(({ icon: Icon, text }) => (
            <div
              key={text}
              className="flex items-start gap-3 text-sm text-muted-foreground"
            >
              <Icon
                className="w-4 h-4 text-primary shrink-0 mt-0.5"
                aria-hidden="true"
              />
              <span>{text}</span>
            </div>
          ))}
        </div>

        {/* Internet Identity explanation */}
        <p className="text-center text-muted-foreground text-xs leading-relaxed max-w-xs">
          Internet Identity is a secure, passwordless authentication system
          built on the Internet Computer. Your identity is self-sovereign and
          private — no email or password required.
        </p>
      </div>
    </div>
  );
}
