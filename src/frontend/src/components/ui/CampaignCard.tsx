import { Link } from "@tanstack/react-router";
import { TrendingUp } from "lucide-react";
import type { ProductReviewPublic } from "../../backend.d";
import { cn } from "../../lib/utils";
import StatusBadge from "./StatusBadge";

interface ReviewCardProps {
  review: ProductReviewPublic;
  className?: string;
  "data-ocid"?: string;
}

export default function CampaignCard({
  review,
  className,
  "data-ocid": dataOcid,
}: ReviewCardProps) {
  return (
    <Link
      to="/products/$slug"
      params={{ slug: review.slug }}
      data-ocid={dataOcid}
      className={cn(
        "block group card-elevated border border-border rounded-xl overflow-hidden",
        "hover:border-primary/40 hover:shadow-md transition-all duration-200",
        className,
      )}
    >
      <div className="relative h-40 bg-muted/40 overflow-hidden">
        {review.imageUrl ? (
          <img
            src={review.imageUrl}
            alt={review.title}
            className="w-full h-full object-cover group-hover:scale-105 transition-transform duration-300"
          />
        ) : (
          <div className="w-full h-full flex items-center justify-center">
            <TrendingUp className="w-12 h-12 text-muted-foreground/30" />
          </div>
        )}
        <div className="absolute top-3 right-3">
          <StatusBadge
            status={review.isPublished ? "published" : "draft"}
            dot
          />
        </div>
      </div>
      <div className="p-4 flex flex-col gap-2">
        <h3 className="font-display font-semibold text-base text-foreground line-clamp-1 group-hover:text-primary transition-colors">
          {review.title}
        </h3>
        <p className="text-muted-foreground text-xs line-clamp-2">
          {review.summary}
        </p>
        <div className="flex items-center justify-between pt-2 border-t border-border">
          <span className="text-xs text-muted-foreground capitalize">
            {review.category}
          </span>
          <span className="text-xs font-semibold text-primary">
            {Number(review.rating)}/100
          </span>
        </div>
      </div>
    </Link>
  );
}
