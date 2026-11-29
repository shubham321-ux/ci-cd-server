
const express = require("express");
const crypto = require("crypto");
const { execFile } = require("child_process");

const app = express();

const PORT = 9000;
const SECRET = process.env.WEBHOOK_SECRET;
const REPOSITORY = process.env.GITHUB_REPOSITORY;
const BRANCH = "main";

let isDeploying = false;

// Verify GitHub signature using raw request body
app.post(
  "/github-webhook",
  express.raw({ type: "application/json" }),
  (req, res) => {
    const signature = req.headers["x-hub-signature-256"];

    if (!signature || !SECRET) {
      return res.status(401).send("Missing signature or secret");
    }

    const expected =
      "sha256=" +
      crypto.createHmac("sha256", SECRET).update(req.body).digest("hex");

    const actualBuffer = Buffer.from(signature);
    const expectedBuffer = Buffer.from(expected);

    if (
      actualBuffer.length !== expectedBuffer.length ||
      !crypto.timingSafeEqual(actualBuffer, expectedBuffer)
    ) {
      return res.status(401).send("Invalid signature");
    }

    const event = req.headers["x-github-event"];

    if (event === "ping") {
      return res.send("Webhook connected!");
    }

    if (event !== "push") {
      return res.send("Event ignored");
    }

    const payload = JSON.parse(req.body.toString());

    if (payload.repository?.full_name !== REPOSITORY) {
      return res.status(403).send("Wrong repository");
    }

    if (payload.ref !== `refs/heads/${BRANCH}`) {
      return res.send("Branch ignored");
    }

    if (isDeploying) {
      return res.status(409).send("Deployment already running");
    }

    isDeploying = true;

    // Respond immediately; deployment continues in background
    res.status(202).send("Deployment started");

    execFile("bash", ["/srv/cicd/deploy.sh"], (error, stdout, stderr) => {
      if (error) {
        console.error("Deployment failed:", error.message);
        console.error(stderr);
      } else {
        console.log("Deployment successful!");
      }

      console.log(stdout);
      isDeploying = false;
    });
  }
);

// Health check
app.get("/", (req, res) => {
  res.send("CI/CD server is running");
});

app.listen(PORT, "127.0.0.1", () => {
  console.log(`CI/CD server running on port ${PORT}`);
});
