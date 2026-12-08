# ros2-llm-pick-place

A **simulated** UR5e robot arm that picks up objects from a plain-language command,
such as *"put the red cube in the bin"*.

- **Perception:** RGB-D camera in Gazebo → OpenCV detection → 3D poses in the robot frame (TF2)
- **Planning:** MoveIt 2 motion planning, wrapped in a ROS 2 action server
- **Language:** an LLM turns the sentence into a structured command, which is checked against
  the detected objects before anything moves (with a rule-based fallback that needs no API key)
- **Engineering:** Docker dev environment, pytest + launch_testing, GitHub Actions CI

**Stack:** ROS 2 Jazzy · MoveIt 2 · Gazebo Harmonic · ros2_control · Python · OpenCV · Docker

> Status: work in progress. See [docs/BUILD_PLAN.md](docs/BUILD_PLAN.md).

## Quick start (macOS or Linux, with Docker)

```bash
docker compose build          # first time only, downloads several GB
docker compose up -d
docker compose exec dev bash  # a shell inside the container
```

If `docker compose` gives "unknown flag", start Docker Desktop first, or use `docker-compose` (with a hyphen).

Open **http://localhost:6080/vnc.html** to see the desktop (Gazebo, RViz).

Inside the container:

```bash
cd /ws && colcon build --symlink-install && source install/setup.bash
```

## Known limitations

- Simulation only, not tested on a physical robot.
- Rendering is software-only inside Docker on macOS, so Gazebo runs slower than real time.
