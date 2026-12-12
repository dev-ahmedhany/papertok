# Notes (agent 2 — reels)

- `todo` uses `python -m backend.ingest pending` when that module exists and prints arXiv ids;
  otherwise it reads the db directly (hot top 40, trending top 40, new, rest).
- Fixture `0000.00002` was fixed by the coordinator (22 s); the fixture test now has no exception.

## Accuracy review #1 (15 random reels, all six tracks, compared line by line with the abstracts)

Sample: 2612.13564, 09497, 11333, 13578, 08803, 12787, 12967, 13627, 13360, 08887, 13548, 13556, 13688, 09934, 05657.
Unchanged (checked, backed by the abstract): 2612.12967, 2612.05657.

| Paper | What I changed and why |
|---|---|
| 2612.13564 | Removed the invented "where did they build a road?" example and "20 years of satellite photos" (twenty years is only the Prague aerial set). Removed "cities, forests and disasters" (not in abstract). |
| 2612.09497 | Hook/why said "robots" and "fewer real-world trials"; the abstract is about RL with expressive policies on 10 sparse-reward tasks. Reworded. |
| 2612.11333 | Last step "Offline model improves" -> "Keep offline skills" (abstract: offline understanding is preserved, not improved). |
| 2612.13578 | Named the system (Scannolo); added stat 13 previously unknown vulnerabilities; why now gives 49 of 73 confirmed, 34 found by no other tool. |
| 2612.08803 | Hook had no conditions: now "under certain faults ... masking helped". Stat label now says "secret vector" and "0/400 with masking". Why said "hardware faults"; tests were emulated binaries, so reworded. |
| 2612.12787 | Why "reality check before agents touch live networks" was hype -> states the gap between knowledge and reliable decisions. Stat now 40.0% (best local model, level 2). |
| 2612.13627 | "Run it on any chip" -> "six kinds of hardware" (six backends in the abstract). |
| 2612.13360 | Why "tools designed for crowded, multilingual hospitals" was not a finding. Now: 8,818 consultations / 134 physicians, doctors narrowed use or stopped, scribes need sources beyond speech and provenance. |
| 2612.08887 | Added the 12-14% success drop; steps title said "five shifts" with four items; why made specific. |
| 2612.13548 | Replaced the vague "harder to guarantee" with the measured result (188 of 395 ran as expected, 48%); why now matches findings. |
| 2612.13556 | "Nudge the Sun" -> shift of the Solar System's centre of mass; why now states the actual limit (Sun-mass object, 0.14 pc, 100 km/s). |
| 2612.13688 | Hook "hear black holes loud and clear" was hype; point now says biases are significant and worst for heavy systems; why states the need to improve models. |
| 2612.09934 | Added stat 66.3x (345-frame videos, one Ascend 910B); why mentions the phone NPU. |

Pattern to watch: my "why" scenes were the most likely to claim more than the abstract says.

## Accuracy review #2: sweep of every `why` scene and every `stat`

**Stats:** all 257 stat numbers were checked as literal strings against the abstracts; none was missing. One label was
ambiguous and was reworded (2612.10446: 86.6x is with few-step distillation, 12.8x is training-free on images).

**Why scenes:** all 257 read against their abstracts. 167 were rewritten because they promised applications, benefits or
results the abstract does not state (e.g. "save weeks of training time", "fits phones and small servers", "no loss of convenience",
"Private", "on cheaper hardware", "for sports, robots and video editing", "beautiful graphics"). Replacements state what the
abstract reports, often with its own number. Old line -> new line:

| Paper | Old | New |
|---|---|---|
| 2605.16342 | Cheaper, smarter training for a new kind of language model. | A plug-in that improved results on seven benchmarks, with no extra forward cost for its step weights. |
| 2606.21136 | Agents that plan long, multi-step jobs more accurately, from data alone. | VAST beat fixed-horizon baselines on 50 OGBench tasks, most clearly on long, complex ones. |
| 2609.33066 | A thought experiment in AI that fits inside smart-contract limits. | The authors certify 20 theorems in Lean 4 for their constant-storage design. |
| 2610.37599 | Shows exactly where on-device models still trail big server ones. | A benchmark built to expose gaps between on-device and server-side image models. |
| 2611.35512 | Image AI with controls that you can see and reuse. | Controls attached to prompt words let you explore choices the prompt leaves open. |
| 2611.35666 | Simpler pipelines for finding the exact video you mean. | Splitting the query did not help: judging the whole query worked better on descriptions. |
| 2611.38753 | Lifelike, quick avatars for calls, games and virtual worlds. | A one-step diffusion model for animatable head avatars from a single image. |
| 2611.40749 | Trustworthy simulations built from real footage, for robots and games. | Code2RSI improved reconstruction quality and task performance in its tests. |
| 2612.00324 | Private, on-device emotion sensing, with no cloud needed. | A tiny model that estimates voice emotion directly on iPhone and Android. |
| 2612.00568 | Smaller, faster models, with less loss of accuracy. | RFS beat strong quantisation baselines across many model types and tasks. |
| 2612.01887 | Robots that keep getting better in a new home, with little human help. | Learning from its own failed attempts can reduce the need for expert corrections. |
| 2612.02194 | Robot hands that handle new motions without hours of per-case tuning. | ReDexT adapts to new motions with one shared residual policy, without per-trajectory optimisation. |
| 2612.02290 | Reliable long robot tasks, with skills that carry from sim to real. | Evolved controllers worked in simulation, and the paper also tests transfer to real robots. |
| 2612.03308 | Sharper, faster autoregressive image generation. | CHARM reaches 1.64 FID on ImageNet 256 and raises throughput by up to 19.75x. |
| 2612.05042 | Cleaner removal and insertion for photo and design workflows. | Cleaner object removal and insertion, with shadows and reflections handled as part of the edit. |
| 2612.06285 | Phone assistants that run locally, faster and cheaper, with less battery drain. | The policy beat GUI-based and frontier baselines on success versus efficiency, on-device. |
| 2612.06486 | Virtual cities that look the same when you return. | MemCWM gives code-based worlds a way to remember how a place looked. |
| 2612.06757 | Smarter AI training that creates practice, not just picks from old tasks. | CASE trains on tasks near the model's limit, plus new problems aimed at its repeated failures. |
| 2612.07018 | AI help for historians decoding the earliest Chinese writing. | A dataset of 17,491 rubbings to help AI read oracle bone inscriptions step by step. |
| 2612.07734 | Fast, cheap robot brains that fit on the factory floor. | A compact policy that fits an industrial setting where the task is already known. |
| 2612.07980 | Robots that recover from mistakes instead of compounding them. | AOPSI raised success by 3.2 points on RoboCasa and 15.6 on the first composite task. |
| 2612.08204 | Controllable AI for science, medicine and maps. | Tested on 3D chest CT synthesis and satellite image generation. |
| 2612.08857 | Cheaper, smarter reasoning, with no training and no tuning. | F2R recovers 79.5% of majority voting's gain at 4% of its cost, with no training. |
| 2612.09310 | More stable, repeatable self-distillation for language models. | ECOS improved performance and cross-seed stability across fifteen task-scale settings. |
| 2612.09390 | Sharper tests for vision AI, and clearer clues about why it fails. | Drawing a model's internal view found 2.2-4.1x more failing questions than direct generation. |
| 2612.09674 | Single models that see and create without trade-offs. | Fuxi coordinates understanding and generation at three levels inside one model. |
| 2612.09718 | Dexterous robots could soon learn from everyday human videos, not costly demos. | DexWAM, pretrained on over 50K hours of human video, beat strong baselines in tests. |
| 2612.09775 | Better fact updates, with no full retraining. | CaKE+ improved how edited facts are used in multi-hop questions, while preserving other abilities. |
| 2612.10013 | Finer feedback, so robots learn faster from both wins and fails. | RoboProgress is a robot reward model that estimates task progress frame by frame. |
| 2612.10113 | Synthetic eye data for research and training, with matched views. | Synthetic volumes matched real ones in five of six classifier tests, and helped when real scans were scarce. |
| 2612.10181 | Humanoids that carry heavy things without burning out. | MuscleMan refines motions to stay within torque and estimated thermal limits. |
| 2612.10316 | Showing the weak spots first helps builders harden voice AI before attackers do. | Defences that blunt older audio attacks may not stop a stronger one. |
| 2612.10354 | Leaner code means cheaper, faster work for every AI that touches it. | Agents used 36.5% fewer tokens on Detectron2 tasks with the rewritten code. |
| 2612.10398 | Quick, detailed 3D scans from ordinary photo sets. | VSurf had better geometric accuracy than other feed-forward methods across datasets. |
| 2612.10420 | Digital parts that really fit, a big deal for assembly and repair. | The goal: a completed part that matches the photo and fits its mating part. |
| 2612.10500 | Smoother, better-coordinated two-handed robots with no extra modules. | DiscoFlow gives each arm its own flow and aligns them, with no extra module. |
| 2612.10550 | Dexterous robots could learn tool use from a few gentle human corrections. | With 20 corrective episodes per task, success rose from 0.29 to 0.69 on six real-robot tasks. |
| 2612.10741 | General household robots could learn from the huge pool of human video online. | Up to 10k hours of human first-person video improved humanoid control in tests. |
| 2612.10781 | Better data filtering, for robots that move on cue and handle new views. | Task success alone is not enough to decide which robot demonstrations to keep. |
| 2612.10823 | Smaller image models that still draw well. | TinyLoop cut DiT-XL/2's parameters by 49.6%, with FID rising from 2.27 to 2.76. |
| 2612.10857 | Better learning on long, multi-turn tool tasks, with fewer samples. | PAC gave 2.4x end-to-end speedup, and 3.1x fewer tokens with higher accuracy. |
| 2612.10865 | Sharper 3D maps from photos, with weights and code released openly. | LoopMap beat feedforward and optimisation baselines on average across 23 datasets. |
| 2612.10884 | A reality check for agents that promise to remember and improve. | A reality check on whether agents' memory mechanisms really help over very long tasks. |
| 2612.10949 | Faster discovery of ad-spend algorithms, by reusing what earlier searches learned. | The best bidding policy raised GMV by 3.1% in tests, and by 6.67% in an 11-day online A/B test. |
| 2612.10961 | Foundation models that keep learning from new sensors, even with very little data. | The paper offers practical guidance for adapting foundation models to new kinds of input. |
| 2612.11007 | Data collected once can teach many different robots. | Policies tuned on transferred data reached 78.3-85.0% mean success on two real robots. |
| 2612.11037 | Faster, tidier figures for researchers and students. | PaperAvocado generates editable diagrams from methodology descriptions. |
| 2612.11071 | Toward full AI-assisted film production, from script to screen. | A framework that pairs a director LLM with video diffusion for 1080p film production. |
| 2612.11154 | Visual AI that handles harder questions without getting lost. | Delegating subtasks to short-lived subagents avoids a cluttered shared context. |
| 2612.11205 | Image models that fix their own blind spots, such as garbled text in pictures. | SAIL-RL beat fixed prompts on word accuracy (59.53 vs 41.73) with FLUX.2. |
| 2612.11262 | A deeper theory of why language models agree on meaning across languages. | Translated sentences share large-scale activity patterns, like critical systems in physics. |
| 2612.11280 | Science that is faster, and still testable and understandable by humans. | Learned simulation programs can be run, read and edited like hand-written ones. |
| 2612.11333 | Live assistants that watch a stream and respond at the right moment. | StreamAPD matched or beat StreamAgent and kept offline skills, with gains of up to +28.40 points. |
| 2612.11348 | Fairer music AI, judged on both creativity and craft. | A balanced benchmark of human-made and AI music, vocal and instrumental. |
| 2612.11416 | Quick, reliable choices for AI that clicks screens and moves robots. | VLX-Decide scores candidate choices in one forward pass. |
| 2612.11421 | Pinpoint slow GPUs and stalls, and save weeks of expensive training time. | MGraph combines light runtime observation with a dependency-graph model of LLM training. |
| 2612.11463 | Hours-long video understanding that stays affordable. | CausalViT handles millions of visual tokens with constant history memory. |
| 2612.11484 | Frontier-level AI that works on many chip types, not just one. | An open-weight model built to run efficiently across a broad range of accelerators. |
| 2612.11533 | Compact AI that also answers quickly, so it fits phones and small servers. | LoopMax speeds up decoding 9.9x on average across seven benchmarks. |
| 2612.11567 | Self-improving AI infrastructure, with checks that keep it honest. | Each version is verified by an independent check before the optimiser builds on it. |
| 2612.11570 | 3D assets with separate, closed parts that are ready for games and design. | PartBloom keeps part-level structure while preserving the generator's visual quality. |
| 2612.11634 | Robots that can handle cables and tubes in factories, cars and hospitals. | R-HDLO reached 81.3% routing success in simulation, against 25.0% for the best single-source model. |
| 2612.11656 | Robots that plan and act from video, with lower delay and fewer extras. | UniWAVE outperformed baselines on policy generation, world modelling and inverse dynamics. |
| 2612.11686 | One model for editing and filmmaking that once needed several tools. | One model replaces separate models for different 4D composition tasks. |
| 2612.11702 | Virtual worlds that stay consistent when you walk back to where you started. | The WorldRender-trained model beat closed-source models on revisit consistency. |
| 2612.11709 | Robots and cars that understand what you mean, not only what you name. | WorldGround3D finds objects in 3D from free-form language queries. |
| 2612.11711 | More reliable AI agents that can use websites and apps for you. | ADM raised web-task success, and reached 60.1% on OSWorld-Verified with a 9B model. |
| 2612.11712 | 3D models you can tweak with a few numbers instead of rebuilding them. | Code-Any-Shape outputs editable 3D programs and matches agent methods at roughly 200x lower cost. |
| 2612.11715 | Faster 3D vision from many views, on cheaper hardware. | LoopViM matched a full-attention baseline with 4.7x less computation. |
| 2612.11717 | Sharper, steadier live 3D for AR, VR and spatial computing. | PointSplatV2 aims at stable, compact live 4D reconstruction for immersive uses. |
| 2612.11879 | Cheaper model development, with fewer GPU hours spent on evaluation. | Task vector reuse is a lower-cost alternative to fine-tuning every checkpoint. |
| 2612.11880 | Interactive worlds you can inspect, edit and test, with beautiful graphics. | EdenLive renders proxy or recorded videos into detailed video in real time. |
| 2612.12068 | Robots and phones can navigate with whatever camera they have. | One-VIO starts with no calibration, and with the official one matches the best systems on most tests. |
| 2612.12113 | Faster image generation, with no extra training. | A training-free sampler that grows resolution with each image's own spectrum. |
| 2612.12225 | Creative AI on a phone, with no cloud and no waiting. | DreamLite2 is a compact model for generating and editing images on mobile devices. |
| 2612.12289 | Faster, cheaper ways to put one robot skill set on many different bodies. | Weights are edited by LLM agents, with no GPU training or original training data. |
| 2612.12298 | Virtual humans that gesture in real time, with natural timing. | UpBeat uses zero audio look-ahead, so gestures depend only on speech already heard. |
| 2612.12434 | Smaller models for biology that scientists can understand and trust. | RiboLoop's loops let researchers trace how RNA information builds up inside the model. |
| 2612.12505 | Faster AI that understands videos with sound, on less hardware. | OmniVol picks input before encoding, so discarded input costs no latency or memory. |
| 2612.12528 | Robots that handle new rooms and new objects better, after 24,000 hours of training. | Aligned representation latents gave state-of-the-art results on RoboTwin and RoboCasa. |
| 2612.12659 | A firmer blueprint for materials that could power fault-tolerant quantum computers. | A bottom-up theory linking short-range physics to the stability of fractional quantum Hall fluids. |
| 2612.12681 | Safer teams of AI agents, even when they talk faster than humans can read. | LatentShield monitors risk at each decision point, without decoding hidden messages to text. |
| 2612.12747 | Richer, faster patient insight for medicine and policy. | A method for collecting patients' own accounts through AI-led, on-demand interviews. |
| 2612.12789 | Faster science runs, with less storage and less waiting. | Smaller streams cut snapshot-output latency by up to 2.85x in a molecular simulation. |
| 2612.12828 | Foundations for swarms and sensor networks that must adapt on their own. | A time-optimal algorithm for counting population size when agents can join or leave. |
| 2612.12850 | Smarter, less wasteful upgrades for the buildings we already have. | A Measure-Model-Make approach to plan renovation with a digital twin and XR. |
| 2612.12894 | Lower backup bills for cloud-hosted machines. | The aim: choose chunk size and compression level to balance cost when backing up VMs. |
| 2612.12904 | Cheaper storage and quicker transfers for any cloud user. | The study balances compression ratio, time and cost on Amazon EC2 instances. |
| 2612.12955 | Design lessons for fairer creative AI. | Findings from ten artists show how they work around bias in image generators. |
| 2612.12957 | Cheaper, faster LLM serving, tuned to the hardware you really have. | QScientist found schemes beyond the Pareto frontier of state-of-the-art quantisation. |
| 2612.12963 | Robots and AR can follow real things through space, not just on screen. | WildTrack3D scored 49.0 vs 30.5 3D AUC on datasets excluded from video training. |
| 2612.12964 | A middle path for sharing graph data without exposing individuals. | Vertex participation privacy is a middle ground between edge-level and node-level protection. |
| 2612.12968 | Humanoids that pick safe, reliable paths to new goals, on one GPU of training. | Risk-calibrated planning cut transition failures 4.7x in the paper's tests. |
| 2612.12969 | Keeps assistants safe while they learn new web and agent skills. | SP-OPD limited safety loss while keeping the downstream gains of distillation. |
| 2612.12990 | Safer thinking models that stay helpful, in both the work and the answer. | VISOR improved safety while keeping more helpfulness and reasoning than baselines. |
| 2612.12992 | Cheaper training for big mixture-of-experts models. | FacetMoE gave up to 2.00x the training throughput of Megatron-Core in tests. |
| 2612.13005 | Quicker 3D city models for maps, planning and simulation. | MetroMesh completes unseen regions, such as the sides hidden behind tall buildings. |
| 2612.13014 | AI that builds its own lab tools could speed up drug design. | With kits, agents beat state-of-the-art methods in inverse RNA folding and other nucleic-acid tasks. |
| 2612.13071 | Check unlearning on the version people really use. | Unlearning that holds on the released model can fade in quantised copies. |
| 2612.13092 | Shows why model owners should not assume weights stay secret. | The attack recovers parameters of a real pretrained model, Pythia-14M, at 32-bit precision. |
| 2612.13130 | Ready-made tools to plan physics at the next generation of colliders. | The new tools were validated on a 10 TeV muon collider scenario. |
| 2612.13146 | Quantum cloud providers will need isolation before finance trusts them. | In simulations from three IBM devices, a neighbour's crosstalk could steer the optimiser's pick. |
| 2612.13150 | Quicker bug-finding, with no index to maintain. | Agentic-Grep cut estimated cost to 40.3% of plain grep's on LocBench. |
| 2612.13170 | Safer robot practice and planning, on predictions you can trust. | ActRefiner improved action-following by 21.0% across 9 world models, keeping video quality. |
| 2612.13187 | Material for training and testing phishing defences, built on real human responses. | The dataset links 36 emails to people's personality traits and phishing judgments. |
| 2612.13205 | Worlds that stay consistent when you wander off and come back. | JanusWorld stores memory inside the generator's own features, with no extra encoder. |
| 2612.13218 | Safer roads, where only trusted parties can warn drivers. | The paper adds who-may-send and who-may-read rules to vehicle safety messages. |
| 2612.13248 | More privacy in everyday sign-in, with no loss of convenience. | UPPIT supports unlinkable accounts, account deletion and key migration. |
| 2612.13253 | Robots that learn from any video they can find, without labelled actions. | One image-only interface covers demonstrations, history and goals for visuomotor control. |
| 2612.13258 | A common scoreboard for the whole world-model race. | WorldAA compares 20 models on 24 benchmarks with one framework. |
| 2612.13275 | Hard numbers on whether open 5G is ready for cities. | Field trials in indoor and outdoor testbeds measure end-to-end performance of multi-vendor 5G Open RAN. |
| 2612.13330 | Charts you can trust, from a plain-English request. | Code is returned only after it runs and produces a chart. |
| 2612.13358 | Real-time video editing for streams and creators. | F2Edit is a framework aimed at real-time streaming video editing. |
| 2612.13366 | Music tools that respect more traditions, not just Western pop. | MultiCover extends piano-cover generation to Greek music and guitar. |
| 2612.13374 | Drones that inspect pipes and ceilings in tight spaces. | The model aims at stable flight while deforming near a ceiling, for tasks like inspection. |
| 2612.13381 | Agents that can heal their memory, without wiping out the good parts. | MemSurgeon cut attack success to 0% while removing at most 0.3% of benign entries. |
| 2612.13385 | Smarter big models without a giant jump in size or cost. | The loop adds 0.74% parameters and matches depth upcycling, which adds 38%. |
| 2612.13387 | Faster, cheaper AI on phones and sensors over weak networks. | CLIC sends only the parts of the data the server asks for, round by round. |
| 2612.13398 | Smoother warehouses and factories, with less waiting. | The method designs roadmaps that account for robot interference and changing demand. |
| 2612.13415 | Gentler, safer soft robots that can hold position without wasting energy. | Separating moving, holding and yielding lets soft muscles hold a load with the pouches off. |
| 2612.13428 | Longer, cheaper video generation from existing models. | VHA bounds the growing KV cache of autoregressive video generation. |
| 2612.13434 | Faster starts for future quantum computers working out new materials and drugs. | Overlapotron predicts a starting circuit for an unseen molecule, with no per-molecule optimisation. |
| 2612.13438 | Cloud-powered robots that still move smoothly on slow links. | LeapBot-CE trains to cope with stale cloud representations. |
| 2612.13444 | Local-language AI search on phones and small servers. | DoZero models have 1.5M to 37.5M parameters, trained from random initialisation. |
| 2612.13468 | Steadier tracking for sports, robots and video editing. | VimoTracker beat the strongest prior method by 7.6 points on challenging real-world benchmarks. |
| 2612.13496 | Sharper 3D views, with no made-up details. | Sample&Fuse got the highest PSNR among evaluated enhancers and cut LPIPS by 38% on average. |
| 2612.13519 | Trustworthy tools for finding bugs in code that runs in browsers. | Proteus is an interval analyser for WebAssembly, written and proved in Lean 4. |
| 2612.13532 | Robots that handle tight fits, wires and fragile things by feel. | TouchAtlas has 32,081 trajectories, and TouchCompass closes the touch feedback loop. |
| 2612.13533 | Mapping in the dark, from caves and tunnels to unlit rooms. | AERIS-SLAM targets robots in low-light and unlit environments. |
| 2612.13541 | Quicker replies from a new kind of language model. | dLLMSlice raised goodput by 15-45% over Sangam under high load. |
| 2612.13543 | Voice assistants that truly listen to the sounds around them. | BTA improves nonspeech accuracy with 43-55% of the trainable parameters of conventional LoRA. |
| 2612.13554 | Worth knowing when you design logins and storage. | The paper demonstrates both collision types with OpenSSL. |
| 2612.13564 | A faster way to search decades of Earth-observation images. | ChangeScan is best overall on both datasets and answers a query in under a second. |
| 2612.13580 | Faster, safer robots driven by coding AI, with no robot-specific training. | FlashRUA hit 60.0% success on libero_spatial tasks, 3.0x Step-Wise RUA, at 3.15x lower wall time. |
| 2612.13597 | Strong forecasts without building a custom model for every dataset. | TimeH2O-v1 ranks first on fev-bench as of October 2026 (skill score 50.83%). |
| 2612.13607 | Faster, cheaper LLM serving at data-centre scale. | TraCT gave 2.6x lower average TTFT than LMCache in the paper's main test. |
| 2612.13610 | A light, general tool for sensors, finance and any series of numbers. | TS-ICL v2 has 39M parameters and delivers strong zero-shot forecasts. |
| 2612.13613 | Pick the right chip before a robot goes live. | VLA-HIL runs real embedded hardware inside a physics simulation to test closed-loop performance. |
| 2612.13616 | A shared vocabulary for safer rules and regulation of driverless fleets. | A shared taxonomy of remote support functions, built from 38 situations. |
| 2612.13627 | Portable, checkable ML code for both engineers and AI agents. | Blaze matches or outperforms specialised inference engines on the hardware tested. |
| 2612.13633 | Safer learning after deployment, even from untrusted users. | SafeDTL lets the agent's own visual evidence decide what it learns. |
| 2612.13634 | Theory that tells builders how little tuning data they can get away with. | The main result is an upper bound on how much tuning data a near-optimal schedule needs. |
| 2612.13637 | Video AI you can trust for training, planning and factory simulation. | FORGE-Bench scores industrial video models on logic, geometry, physics, timing, fidelity and usefulness. |
| 2612.13645 | A way to inspect and steer robot AI before it acts in the physical world. | The method amplifies chosen concepts on OpenVLA with no additional training data. |
| 2612.13651 | Helps defenders find hidden holes before attackers do. | ARGOT uses a natural-language layer to guide vulnerability discovery. |
| 2612.13659 | Clarifies which mirror motions are physically realistic. | The study links divergences to discontinuities in the mirror's velocity and acceleration. |
| 2612.13660 | A fresh answer to a deep puzzle at the heart of modern AI. | The paper proposes 'coherent fitting' as an explanation for how deep learning generalises. |
| 2612.13664 | Smarter decoding for tomorrow's error-protected quantum computers. | A decoder that uses lift structure for binary quantum LDPC codes. |
| 2612.13667 | Shows how much AI understands beyond what it says. | On two models and one benchmark, a linear probe could read answers the models did not give. |
| 2612.13668 | Seamless public audio and assistive listening across large venues. | B-LEgato lets a receiver switch broadcasters without rejoining the broadcast. |
| 2612.13674 | Near-real-time Earth analysis, without giant data downloads. | ORBIT schedules split inference across satellites under eclipse and power limits. |
| 2612.13675 | Agents that squeeze more learning from every interaction. | OSCP builds extra training targets from ordered state changes in successful runs. |
| 2612.13676 | An exact toolkit for studying quantum chaos and information scrambling. | A complete parametrisation of every two-qutrit dual-unitary gate, up to local rotations. |
| 2612.13677 | Maps which dark matter models could explain a rare signal. | The paper tests several dark-matter explanations of one high-energy recoil event. |
| 2612.13678 | Precise, editable control over AI video, by people or by AI agents. | Programs compile into a control video that can be previewed and edited first. |
| 2612.13679 | Faster building blocks for dynamic graph algorithms. | The paper improves on a recent breakthrough for dynamic edge orientation. |
| 2612.13683 | Faster, smoother voice AI in data centres. | OmniCXL carries both large setup objects and small audio chunks over CXL shared memory. |
| 2612.13684 | Voice assistants that feel like talking, not waiting for a turn. | AmphionLive is open source, with data, models and a live agent harness. |
| 2612.13685 | Sets the speed limit for optimisation, the core engine of machine learning. | No fixed-step or adaptive gradient-span method improves on ITEM-x's guarantee. |
| 2612.13687 | A new way to test cosmology against our real universe. | A first constrained realisation of the Universe from DESI observations. |
| 2612.13691 | Shows how rich gravity becomes in a universe with dark energy. | Static black hole uniqueness fails when the cosmological constant is positive. |
| 2612.13693 | A clear map for building faster simulations of quantum matter and error correction. | Tensor-network belief propagation viewed through free energy, with routes beyond the Bethe approximation. |
| 2612.13694 | It is a warning to start moving crypto to quantum-safe cryptography. | The authors estimate at most 13 quantum-networked machines could cut key recovery to about 21 s. |
| 2612.13696 | Links tiny early-universe physics to possible primordial black holes. | The paper computes the abundance of primordial black holes for each nucleation history. |
| 2612.13697 | AI that answers 'how far?' and 'how big?' more reliably. | GeoCompass scored highest among compared models on MindCube, using RGB input alone. |
| 2612.13700 | Online shopping that feels like a real fitting room, in real time. | WearAct targets live try-on with interactions like opening a jacket or lifting a hood. |
| 2612.13701 | Consistent shared worlds for games, VR meetups and AI training. | The twin stores object poses, so a change by one person persists for others. |

Not rewritten (backed by the abstract or review #1 already fixed them): the remaining why scenes, incl. 2612.12967, 2612.05657.

## New papers batch (67 reels)

Written after the accuracy sweep, with the same rules: every number comes from the abstract (the validator checks stat digits), "why" lines restate what the abstract reports, and nothing is promised beyond it. Where the abstract was long I used only the parts I read in full. Workflow for later batches: when the coordinator says "new papers", run `python -m backend.reels todo` and write whatever is missing.

## Automatic reel writing (wave 5): `backend/reels/auto.py`

- Run: `python -m backend.reels.auto` (hourly at :30 via `deploy/reels/papertok-autoreels.{service,timer}`, not installed).
  `--dry-run` prints one full request body + a token/cost estimate with no network and no files written.
  `--collect-only`, `--submit-only`, `--limit N`, `--paper ID` (with `--dry-run`).
- Phase 1 collects ended Message Batches, validates each reel with `validate.py` (catalog-driven) plus
  `extra_checks` here: stat/chart numbers must appear in the abstract, a `quote` must be copied from it. Valid reels are
  written atomically (temp file + `os.replace`) to `$REELS_DATA/reels/`; an invalid one gets ONE synchronous repair call
  with the validator errors, then is recorded as `invalid` and never submitted again. `refusal`/`max_tokens` are
  skipped and logged. Phase 2 submits one batch: papers without a reel, hottest first (HF upvotes + alphaXiv hot rank),
  round robin over archives (cs, math, physics...) so every topic gets some, until `REELS_DAILY_MAX` (150) is reached.
- State and cost log: `$REELS_DATA/auto_reels.db` (batches, per-paper status, usage per call). Prices in `PRICE`
  (Sonnet 5.5: $2 in / $10 out per MTok, cache read $0.10, cache write assumed 1.25x input, batches -50%).
- Scene types come from the shared catalog (`backend/reels/catalog.py`); `REELS_MAX_LEVEL` limits the level offered.
  The JSON schema is generated from the catalog without length limits (the guide states them, `validate.py` enforces
  them). If the API rejects the schema, the run switches (stored in the state DB) to a small generic scene schema.
- Dependency: the official `anthropic` SDK (`pip install anthropic`), imported only for real runs. I did NOT edit the
  shared `backend/requirements.txt`: add it there before installing the timer. Key: `ANTHROPIC_API_KEY` in
  `~/.papertok-reels.env`. The real API has not been called; the tests use a fake client.
- Gold examples for the prompt: `backend/reels/gold/*.json` (3 reviewed reels with their abstracts).

### Interest links (see ~/coord/wave5-interest-links.md, section 3)
- `auto.py` picks interest papers first: for every enabled `catalog/interests/*.json` it counts the tagged papers
  (`paper_interests`) that already have a reel or a batch in flight, and submits the missing ones (hottest first)
  until `min_reels` is reached; the normal per-archive queue fills the rest of the batch. No `paper_interests`
  table yet = no priority, nothing breaks.
- Prompt rule for health papers (preprint wording, no clinical advice, design + sample size + a limitation, numbers
  only from the abstract). Non-arXiv papers add a `Source: <source> preprint` line to the user turn.
- Voice: the hourly voice job (`~/voice-gen/gen.py`, af_heart) voices every reel in the live reels folder that has no
  audio, so new reels are voiced at the next :50. I made it speak `quote` scenes and, for any newer catalog type, the
  scene's `caption`; before that those scenes were silent.
