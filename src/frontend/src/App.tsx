import { QueryClient, QueryClientProvider } from "@tanstack/react-query";
import { RouterProvider, createRouter } from "@tanstack/react-router";
import { ThemeProvider } from "next-themes";
import { Toaster } from "./components/ui/sonner";
import { ProfileProvider } from "./contexts/ProfileContext";
import { routeTree } from "./routeTree";

const queryClient = new QueryClient({
  defaultOptions: {
    queries: {
      staleTime: 30_000,
      retry: 2,
    },
  },
});

const router = createRouter({ routeTree });

declare module "@tanstack/react-router" {
  interface Register {
    router: typeof router;
  }
}

export default function App() {
  return (
    <QueryClientProvider client={queryClient}>
      <ThemeProvider attribute="class" defaultTheme="dark" enableSystem={false}>
        <ProfileProvider>
          <RouterProvider router={router} />
          {/* Toaster must live outside RouterProvider so toasts survive route changes */}
          <Toaster richColors position="top-right" />
        </ProfileProvider>
      </ThemeProvider>
    </QueryClientProvider>
  );
}
