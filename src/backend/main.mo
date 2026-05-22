// Composition root — wires stable state and includes all domain mixins
import Common "types/common";
import RTypes "types/review";
import BTypes "types/blog";

import ReviewApi "mixins/review-api";
import BlogApi "mixins/blog-api";
import AdminApi "mixins/admin-api";
import Migration "migration";
import ReviewLib "lib/review";
import BlogLib "lib/blog";

import Map "mo:core/Map";
import Principal "mo:core/Principal";

(with migration = Migration.run)
actor {
  // ── Product review state ───────────────────────────────────────────────────
  let reviews = Map.empty<Text, RTypes.ProductReview>();
  let reviewState = { var nextId : Nat = 0 };

  // ── Blog post state ────────────────────────────────────────────────────────
  let posts = Map.empty<Text, BTypes.BlogPost>();
  let blogState = { var nextId : Nat = 0 };

  // ── Admin state ────────────────────────────────────────────────────────────
  // admins: UserId → addedAt timestamp
  let admins = Map.empty<Common.UserId, Common.Timestamp>();

  // ── Sample data seeding ───────────────────────────────────────────────────
  private func initSampleData() {
    if (reviews.size() > 0) return;

    let sysId = Principal.fromText("aaaaa-aa");

    // ── Product Reviews ──
    ignore ReviewLib.createReview(
      reviews, reviewState,
      "MacBook Pro M4 Max 16\"",
      "macbook-pro-m4-max-16",
      #laptop,
      "Apple's M4 Max chip delivers unprecedented performance for AI training and video editing workflows, making it the definitive laptop for serious AI content creators.",
      { cpu = "Apple M4 Max (14-core)"; gpu = "40-core GPU"; ram = "128GB Unified Memory"; storage = "2TB SSD"; display = "16.2\" Liquid Retina XDR (3456×2234)"; battery = "100Wh, 22hrs claimed"; price = "$3,999" },
      [{ name = "Cinebench R24 (Multi)"; score = 3800; unit = "pts"; notes = ?"Best-in-class laptop score" }, { name = "AI Inference (Llama 3 8B)"; score = 95; unit = "tok/s"; notes = ?"On-device via MLX" }],
      [{ text = "Exceptional AI/ML performance via MLX framework"; sentiment = #pro }, { text = "Industry-leading battery life"; sentiment = #pro }, { text = "Premium price"; sentiment = #con }, { text = "Limited to macOS ecosystem"; sentiment = #con }],
      [#aiTraining, #videoEditing],
      399900, #flagship,
      ?"https://images.unsplash.com/photo-1517336714731-489689fd1ca8?w=800",
      9, sysId,
    );

    ignore ReviewLib.createReview(
      reviews, reviewState,
      "ASUS ProArt Studiobook 16 OLED",
      "asus-proart-studiobook-16-oled",
      #laptop,
      "The ProArt Studiobook 16 targets professional creators with its OLED display and powerful RTX 4080 GPU, delivering exceptional color accuracy and rendering performance.",
      { cpu = "Intel Core i9-13980HX"; gpu = "NVIDIA RTX 4080 12GB"; ram = "64GB DDR5"; storage = "2TB NVMe SSD"; display = "16\" 3.2K OLED (120Hz)"; battery = "90Wh"; price = "$3,299" },
      [{ name = "Cinebench R24 (Multi)"; score = 3100; unit = "pts"; notes = null }, { name = "Blender BMW"; score = 180; unit = "sec"; notes = ?"GPU render" }],
      [{ text = "Stunning OLED display with factory color calibration"; sentiment = #pro }, { text = "Excellent for 3D rendering and video editing"; sentiment = #pro }, { text = "Runs hot under sustained load"; sentiment = #con }],
      [#videoEditing, #rendering],
      329900, #highEnd,
      ?"https://images.unsplash.com/photo-1593642632559-0c6d3fc62b89?w=800",
      8, sysId,
    );

    ignore ReviewLib.createReview(
      reviews, reviewState,
      "Razer Blade 16 RTX 4090",
      "razer-blade-16-rtx-4090",
      #laptop,
      "Razer's flagship combines the RTX 4090 Mobile with a stunning 240Hz display in a premium aluminum chassis — a powerhouse for AI workloads and gaming alike.",
      { cpu = "Intel Core i9-14900HX"; gpu = "NVIDIA RTX 4090 16GB Mobile"; ram = "64GB DDR5"; storage = "2TB NVMe SSD"; display = "16\" QHD+ (2560×1600, 240Hz)"; battery = "95.2Wh"; price = "$4,499" },
      [{ name = "3DMark Time Spy"; score = 16800; unit = "pts"; notes = null }, { name = "CUDA AI Training (ResNet50)"; score = 420; unit = "img/s"; notes = null }],
      [{ text = "Top-tier GPU performance in a slim chassis"; sentiment = #pro }, { text = "Excellent build quality"; sentiment = #pro }, { text = "Very expensive"; sentiment = #con }, { text = "Battery drains fast under load"; sentiment = #con }],
      [#gaming, #aiTraining],
      449900, #flagship,
      ?"https://images.unsplash.com/photo-1629131726692-1accd0c53ce0?w=800",
      8, sysId,
    );

    ignore ReviewLib.createReview(
      reviews, reviewState,
      "Dell XPS 15 RTX 4070",
      "dell-xps-15-rtx-4070",
      #laptop,
      "The XPS 15 remains one of the best all-around creative laptops, balancing performance, portability, and display quality for content creators who need versatility.",
      { cpu = "Intel Core i9-13900H"; gpu = "NVIDIA RTX 4070 8GB"; ram = "64GB DDR5"; storage = "1TB NVMe SSD"; display = "15.6\" OLED (3456×2160, 60Hz)"; battery = "86Wh"; price = "$2,699" },
      [{ name = "Premiere Pro Export (4K H.264)"; score = 38; unit = "min"; notes = ?"30-min timeline" }, { name = "3DMark Time Spy"; score = 10500; unit = "pts"; notes = null }],
      [{ text = "Beautiful OLED display"; sentiment = #pro }, { text = "Premium design and build"; sentiment = #pro }, { text = "Limited GPU memory for large AI models"; sentiment = #con }],
      [#videoEditing, #generalCreation],
      269900, #highEnd,
      ?"https://images.unsplash.com/photo-1588872657578-7efd1f1555ed?w=800",
      8, sysId,
    );

    ignore ReviewLib.createReview(
      reviews, reviewState,
      "Lenovo ThinkPad X1 Carbon Gen 12",
      "lenovo-thinkpad-x1-carbon-gen-12",
      #laptop,
      "The ThinkPad X1 Carbon Gen 12 prioritizes portability and productivity for creators on the move, with solid performance for lighter creative tasks.",
      { cpu = "Intel Core Ultra 7 165U"; gpu = "Intel Arc Graphics"; ram = "32GB LPDDR5"; storage = "1TB NVMe SSD"; display = "14\" IPS (2880×1800)"; battery = "57Wh, 15hrs claimed"; price = "$1,899" },
      [{ name = "Cinebench R24 (Multi)"; score = 1150; unit = "pts"; notes = null }, { name = "Battery Life (Mixed)"; score = 13; unit = "hrs"; notes = null }],
      [{ text = "Ultra-lightweight at 1.12kg"; sentiment = #pro }, { text = "Exceptional keyboard for long writing sessions"; sentiment = #pro }, { text = "Integrated GPU limits GPU-accelerated tasks"; sentiment = #con }],
      [#generalCreation],
      189900, #midRange,
      ?"https://images.unsplash.com/photo-1541807084-5c52b6b3adef?w=800",
      7, sysId,
    );

    ignore ReviewLib.createReview(
      reviews, reviewState,
      "NVIDIA GeForce RTX 4090",
      "nvidia-rtx-4090",
      #gpu,
      "The RTX 4090 is the undisputed king for AI content creators — with 24GB GDDR6X VRAM and Ada Lovelace architecture, it handles any AI workload you can throw at it.",
      { cpu = "N/A (discrete GPU)"; gpu = "NVIDIA Ada Lovelace, 16384 CUDA cores"; ram = "24GB GDDR6X"; storage = "N/A"; display = "N/A"; battery = "N/A"; price = "$1,599" },
      [{ name = "3DMark Time Spy Extreme"; score = 21500; unit = "pts"; notes = null }, { name = "Stable Diffusion (512×512)"; score = 85; unit = "it/s"; notes = ?"SDXL batch" }, { name = "CUDA AI Training (RTX-perf)"; score = 1000; unit = "img/s"; notes = ?"ResNet50" }],
      [{ text = "Best AI/ML GPU for consumers"; sentiment = #pro }, { text = "24GB VRAM handles all current LLMs"; sentiment = #pro }, { text = "Runs every image generation model"; sentiment = #pro }, { text = "Very high power consumption (450W TDP)"; sentiment = #con }, { text = "Expensive"; sentiment = #con }],
      [#aiTraining, #rendering],
      159900, #flagship,
      ?"https://images.unsplash.com/photo-1591488320449-011701bb6704?w=800",
      10, sysId,
    );

    ignore ReviewLib.createReview(
      reviews, reviewState,
      "NVIDIA GeForce RTX 4080 Super",
      "nvidia-rtx-4080-super",
      #gpu,
      "The RTX 4080 Super offers near-4090 performance at a more accessible price point, with 16GB VRAM that handles most AI and video editing workflows efficiently.",
      { cpu = "N/A (discrete GPU)"; gpu = "NVIDIA Ada Lovelace, 10240 CUDA cores"; ram = "16GB GDDR6X"; storage = "N/A"; display = "N/A"; battery = "N/A"; price = "$999" },
      [{ name = "3DMark Time Spy Extreme"; score = 17200; unit = "pts"; notes = null }, { name = "Stable Diffusion (512×512)"; score = 68; unit = "it/s"; notes = null }],
      [{ text = "Excellent price-to-performance ratio"; sentiment = #pro }, { text = "16GB VRAM sufficient for most AI models"; sentiment = #pro }, { text = "320W TDP requires good airflow"; sentiment = #con }],
      [#aiTraining, #videoEditing],
      99900, #highEnd,
      ?"https://images.unsplash.com/photo-1555680202-c86f0e12f086?w=800",
      9, sysId,
    );

    ignore ReviewLib.createReview(
      reviews, reviewState,
      "AMD Radeon RX 7900 XTX",
      "amd-rx-7900-xtx",
      #gpu,
      "AMD's flagship GPU packs 24GB GDDR6 memory at a lower price than the RTX 4090, making it appealing for video editors who need VRAM without the NVIDIA premium.",
      { cpu = "N/A (discrete GPU)"; gpu = "AMD RDNA 3, 6144 Stream Processors"; ram = "24GB GDDR6"; storage = "N/A"; display = "N/A"; battery = "N/A"; price = "$949" },
      [{ name = "3DMark Time Spy Extreme"; score = 16900; unit = "pts"; notes = null }, { name = "DaVinci Resolve 4K Export"; score = 18; unit = "min"; notes = ?"45-min 4K timeline" }],
      [{ text = "24GB VRAM at a competitive price"; sentiment = #pro }, { text = "Excellent for video editing via OpenCL/ROCm"; sentiment = #pro }, { text = "ROCm AI support lags CUDA ecosystem"; sentiment = #con }],
      [#videoEditing, #rendering],
      94900, #highEnd,
      ?"https://images.unsplash.com/photo-1558618666-fcd25c85cd64?w=800",
      8, sysId,
    );

    ignore ReviewLib.createReview(
      reviews, reviewState,
      "NVIDIA GeForce RTX 4070 Ti Super",
      "nvidia-rtx-4070-ti-super",
      #gpu,
      "The RTX 4070 Ti Super is the sweet spot for content creators: 16GB VRAM, strong CUDA performance, and a reasonable power draw make it a compelling mid-tier choice.",
      { cpu = "N/A (discrete GPU)"; gpu = "NVIDIA Ada Lovelace, 8448 CUDA cores"; ram = "16GB GDDR6X"; storage = "N/A"; display = "N/A"; battery = "N/A"; price = "$799" },
      [{ name = "3DMark Time Spy Extreme"; score = 13100; unit = "pts"; notes = null }, { name = "Stable Diffusion (512×512)"; score = 54; unit = "it/s"; notes = null }],
      [{ text = "16GB VRAM at a mid-range price"; sentiment = #pro }, { text = "Efficient 285W TDP"; sentiment = #pro }, { text = "Not suitable for the largest AI models"; sentiment = #con }],
      [#gaming, #generalCreation],
      79900, #midRange,
      ?"https://images.unsplash.com/photo-1587202372583-049a7b29ca60?w=800",
      8, sysId,
    );

    ignore ReviewLib.createReview(
      reviews, reviewState,
      "AMD Radeon RX 7800 XT",
      "amd-rx-7800-xt",
      #gpu,
      "The RX 7800 XT delivers solid 1440p gaming and basic creative work at an accessible price point, though limited VRAM constrains its AI capabilities.",
      { cpu = "N/A (discrete GPU)"; gpu = "AMD RDNA 3, 3840 Stream Processors"; ram = "16GB GDDR6"; storage = "N/A"; display = "N/A"; battery = "N/A"; price = "$499" },
      [{ name = "3DMark Time Spy"; score = 13900; unit = "pts"; notes = null }, { name = "1440p Gaming Avg"; score = 110; unit = "fps"; notes = ?"Rasterization" }],
      [{ text = "Great 1440p gaming performance"; sentiment = #pro }, { text = "Good value at price"; sentiment = #pro }, { text = "Limited AI/ML support vs NVIDIA"; sentiment = #con }, { text = "Not ideal for serious AI workloads"; sentiment = #con }],
      [#gaming],
      49900, #midRange,
      ?"https://images.unsplash.com/photo-1612865547334-09cb8cb455da?w=800",
      7, sysId,
    );

    // Mark all reviews as published and some as featured
    let reviewIds = reviews.keys().toArray();
    for (rid in reviewIds.values()) {
      switch (reviews.get(rid)) {
        case null {};
        case (?r) {
          let isFeat = r.rating >= 9;
          reviews.add(rid, { r with isPublished = true; isFeatured = isFeat });
        };
      };
    };

    // ── Blog Posts ──
    ignore BlogLib.createPost(
      posts, blogState,
      "Best GPUs for AI Training in 2025: A Creator's Guide",
      "best-gpus-for-ai-training-2025",
      "After testing 8 GPUs with real AI workloads, we rank the best options for AI content creators — from budget picks to professional powerhouses.",
      "# Best GPUs for AI Training in 2025\n\nIf you're an AI content creator, your GPU is your most critical tool. We tested eight cards across Stable Diffusion, LLM inference, and neural network training to bring you this definitive guide.\n\n## Our Test Methodology\n\nWe ran standardized benchmarks including Stable Diffusion XL image generation, LLM inference with Llama 3 models, and ResNet50 training throughput. All tests were conducted on identical systems with 32GB system RAM.\n\n## Top Picks\n\n### RTX 4090 — The Professional Choice\n\nWith 24GB GDDR6X and Ada Lovelace's tensor cores, the RTX 4090 handles every current AI workload. Running Llama 3 70B in 8-bit quantization requires at minimum 20GB VRAM — the 4090 is currently the only consumer card that can do this comfortably.\n\n### RTX 4080 Super — Best Value for Pros\n\nAt $999, the RTX 4080 Super delivers 85% of 4090 performance at 62% of the cost. For creators running SDXL or fine-tuning smaller models, this is the sweet spot.\n\n## Conclusion\n\nFor serious AI work, VRAM is everything. Don't compromise on memory capacity — it's the single biggest bottleneck for AI workloads.",
      #benchmarks,
      "Alex Chen",
      sysId,
      ?"https://images.unsplash.com/photo-1591488320449-011701bb6704?w=800",
      ["gpu", "ai-training", "benchmark", "rtx-4090"],
      12,
    );

    ignore BlogLib.createPost(
      posts, blogState,
      "M4 Max vs RTX 4090: Which Powers Your AI Workflow?",
      "m4-max-vs-rtx-4090-ai-workflow",
      "Apple Silicon vs NVIDIA CUDA — we put both through real AI workflows to determine which platform is right for content creators in 2025.",
      "# M4 Max vs RTX 4090: AI Workflow Showdown\n\nThe landscape of AI computing for creators has never been more interesting. Apple's M4 Max chip uses unified memory and the MLX framework, while NVIDIA's RTX 4090 dominates CUDA-based workflows. Which is right for you?\n\n## The Memory Architecture Difference\n\nApple's unified memory means up to 128GB can be addressed by the M4 Max's GPU — theoretically allowing larger models than the RTX 4090's 24GB GDDR6X. In practice, MLX's memory bandwidth (400 GB/s) is lower than the 4090's (1TB/s), so throughput favors NVIDIA for batch inference.\n\n## Real-World Results\n\n- **Llama 3 70B inference**: M4 Max 128GB: 18 tok/s | RTX 4090: 32 tok/s (8-bit)\n- **Stable Diffusion XL**: RTX 4090: 4.2 it/s | M4 Max: 1.8 it/s\n- **Fine-tuning LoRA (SDXL)**: RTX 4090 wins significantly\n\n## When to Choose M4 Max\n\nIf you value battery life, macOS ecosystem, and running very large models locally, the M4 Max's massive unified memory is unbeatable. For pure inference speed and the CUDA ecosystem, NVIDIA wins.",
      #aiWorkflows,
      "Sarah Kim",
      sysId,
      ?"https://images.unsplash.com/photo-1517336714731-489689fd1ca8?w=800",
      ["apple-silicon", "m4-max", "rtx-4090", "ai-comparison"],
      10,
    );

    ignore BlogLib.createPost(
      posts, blogState,
      "How to Choose a Laptop for Video Editing and AI",
      "how-to-choose-laptop-video-editing-ai",
      "Shopping for a creative laptop is overwhelming. This guide cuts through the noise to tell you exactly what specs matter for video editing and AI workflows.",
      "# How to Choose a Laptop for Video Editing and AI\n\nBuying a laptop for creative work involves more tradeoffs than desktop purchases. Here's what actually matters.\n\n## The Non-Negotiables\n\n### RAM: 32GB Minimum, 64GB Recommended\n\nVideo editing and AI both eat RAM. A 4K timeline with effects can consume 20GB alone. For running local AI models alongside your editing software, 64GB is the new baseline.\n\n### Display: OLED or High-Color-Volume IPS\n\nFor video editing, you need accurate colors. Look for at least 100% DCI-P3 coverage. OLED panels offer perfect blacks and excellent HDR but may have burn-in concerns for static UI elements.\n\n### GPU VRAM: 8GB Minimum for AI\n\nFor Stable Diffusion and basic LLM inference, 8GB is the floor. SDXL runs best with 12GB+. If you're serious about AI, prioritize the laptop with the most VRAM in your budget.\n\n## Our Top Picks by Category\n\n- **Best Overall**: MacBook Pro M4 Max\n- **Best Windows**: ASUS ProArt Studiobook 16\n- **Best Value**: Dell XPS 15 RTX 4070\n\n## What to Skip\n\nDon't buy a laptop with 16GB RAM and integrated graphics for creative work — you'll hit walls immediately.",
      #creatorGuides,
      "Marcus Rodriguez",
      sysId,
      ?"https://images.unsplash.com/photo-1593642632559-0c6d3fc62b89?w=800",
      ["laptop", "buying-guide", "video-editing", "ai-workflow"],
      9,
    );

    ignore BlogLib.createPost(
      posts, blogState,
      "GPU Memory: Why VRAM Matters for AI Content Creators",
      "vram-matters-ai-content-creators",
      "VRAM is the single most important spec for AI workflows. Here's why, how much you need, and what happens when you run out.",
      "# GPU Memory: Why VRAM Matters for AI Content Creators\n\nIf you've tried to run a Stable Diffusion XL model on a GPU with 8GB and hit an out-of-memory error, you've experienced VRAM constraints firsthand. Let's break down exactly what's happening.\n\n## What VRAM Actually Stores\n\nWhen running an AI model, your GPU needs to hold:\n- **Model weights**: For SDXL, this is ~6.5GB in fp16\n- **Activation memory**: Intermediate computations during inference\n- **KV cache**: For LLMs, this grows with context length\n- **Working buffers**: Batch processing overhead\n\n## How Much VRAM Do You Need?\n\n| Task | Minimum | Recommended |\n|------|---------|-------------|\n| SD 1.5 | 4GB | 8GB |\n| SDXL | 8GB | 12GB |\n| Llama 3 8B (fp16) | 16GB | 24GB |\n| Llama 3 70B (8-bit) | 40GB | 80GB |\n\n## Workarounds for Limited VRAM\n\nQuantization (4-bit, 8-bit) reduces model size at the cost of quality. CPU offloading is possible but 10-50x slower. For serious work, there's no substitute for having enough VRAM.",
      #hardwareTrends,
      "Alex Chen",
      sysId,
      ?"https://images.unsplash.com/photo-1555680202-c86f0e12f086?w=800",
      ["vram", "gpu-memory", "stable-diffusion", "llm"],
      8,
    );

    ignore BlogLib.createPost(
      posts, blogState,
      "Benchmark Methodology: How We Test AI Performance",
      "benchmark-methodology-ai-performance",
      "Transparency is core to our reviews. Here's the exact methodology, test systems, and protocols we use when benchmarking hardware for AI workloads.",
      "# Benchmark Methodology: How We Test AI Performance\n\nAt TechForCreators, we believe in full transparency. This document outlines our testing methodology so you can evaluate our results with full context.\n\n## Test Systems\n\nAll GPU tests run on a standardized system:\n- CPU: AMD Ryzen 9 7950X\n- Motherboard: ASUS ProArt X670E-Creator\n- RAM: 64GB DDR5-6000\n- Storage: Samsung 990 Pro 2TB NVMe\n- OS: Ubuntu 22.04 LTS + Windows 11 Pro\n- Driver: Latest stable at time of review\n\n## AI Benchmarks\n\n### Stable Diffusion Throughput\nModel: SDXL 1.0 base, 20 steps, DPM++ 2M Karras, 512×512 and 1024×1024. Measured in iterations/second. Averaged over 5 runs after warmup.\n\n### LLM Inference Speed\nModel: Llama 3 8B in fp16 and 8-bit quantization. Measured in tokens/second for generation. 512-token context, 256-token generation.\n\n### Video Export\nPremiere Pro 2024, 30-minute 4K H.264 timeline with standard LUTs and color grading. GPU acceleration enabled where available.\n\n## What We Don't Test\n\nWe don't test overclocked configurations. We don't use manufacturer-provided systems — all hardware is purchased independently or borrowed through loan programs.",
      #benchmarks,
      "Sarah Kim",
      sysId,
      ?"https://images.unsplash.com/photo-1558618666-fcd25c85cd64?w=800",
      ["methodology", "benchmarks", "transparency", "testing"],
      6,
    );

    ignore BlogLib.createPost(
      posts, blogState,
      "The Creator Workstation Setup for 2025",
      "creator-workstation-setup-2025",
      "Building the ultimate AI content creator workstation in 2025? Here's what to prioritize, what to skip, and the exact builds we recommend at three price points.",
      "# The Creator Workstation Setup for 2025\n\nDesktop workstations offer the best performance per dollar for AI content creation. Here's how to build one.\n\n## Philosophy: GPU First\n\nFor AI workloads, your GPU budget is your most important decision. Always allocate at least 50% of your build budget to the GPU.\n\n## The Three Builds\n\n### Entry Creator ($2,000 budget)\n- GPU: RTX 4070 Ti Super 16GB — $800\n- CPU: AMD Ryzen 7 7700X — $250\n- RAM: 64GB DDR5-5600 — $180\n- Storage: 2TB Samsung 990 Pro — $150\n- Rest: Case, PSU (850W), motherboard — $620\n\n### Pro Creator ($4,000 budget)\n- GPU: RTX 4090 24GB — $1,599\n- CPU: AMD Ryzen 9 7950X — $550\n- RAM: 128GB DDR5-5600 — $320\n- Storage: 4TB NVMe + 4TB HDD — $350\n- Rest: Case, PSU (1000W), motherboard — $1,181\n\n### Professional Studio ($8,000+ budget)\n- GPUs: 2× RTX 4090 (NVLink not supported, but multi-GPU via separate slots) — $3,200\n- CPU: AMD Threadripper PRO — $1,800\n- RAM: 256GB ECC DDR5 — $600\n- Storage: Enterprise NVMe RAID — $800\n- Rest: Server chassis, PSU — $1,600\n\n## Don't Forget\n\nA quality UPS, proper cable management, and adequate cooling are non-negotiable. Downtime from a power surge on a $8,000 workstation is costly.",
      #creatorGuides,
      "Marcus Rodriguez",
      sysId,
      ?"https://images.unsplash.com/photo-1587202372583-049a7b29ca60?w=800",
      ["workstation", "build-guide", "rtx-4090", "desktop"],
      11,
    );

    // Mark all posts as published and some as featured
    let postIds = posts.keys().toArray();
    for (pid in postIds.values()) {
      switch (posts.get(pid)) {
        case null {};
        case (?p) {
          let isFeat = p.readTimeMinutes >= 10;
          posts.add(pid, { p with isPublished = true; isFeatured = isFeat });
        };
      };
    };
  };

  initSampleData();

  // ── Mixin composition ─────────────────────────────────────────────────────
  include ReviewApi(reviews, reviewState, admins);
  include BlogApi(posts, blogState, admins);
  include AdminApi(admins);
};
