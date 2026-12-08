# Build plan: language-commanded pick and place (ROS 2 + MoveIt 2 + Gazebo)

**Goal:** a simulated UR5e arm that picks up coloured cubes. A camera finds the cubes,
and a plain sentence such as "put the red cube in the bin" becomes a ROS 2 action goal.
The repo has Docker, tests and CI.

**Ground rules (these are what make it hold up in an interview)**

1. Type the code yourself, or at least read every line before you run it. When something
   breaks, find out why before you fix it.
2. After each milestone, write 5 to 10 lines in [`notes.md`](notes.md) in your own words.
   Those notes are your interview revision sheet.
3. Commit at the end of every milestone, with a clear message.
4. On the CV it goes under **Projects** with the GitHub link, and the wording says
   *simulation*. Add it only once milestones 1 to 5 work.

**Stack:** ROS 2 **Jazzy** (current LTS, supported until 2029), **Gazebo Harmonic**,
**MoveIt 2**, UR5e from Universal Robots' official packages, Python (`rclpy`), OpenCV, pytest,
Docker, GitHub Actions.

> Why Jazzy and not Humble? Humble reaches end of life in May 2027, and Gazebo Classic (the old
> Humble default) is already end of life. The ROS 2 concepts are the same in both, and
> interviewers ask about concepts. If a job ad says Humble, say you used Jazzy and know the
> differences: Gazebo Harmonic vs Classic, and `ros_gz` vs `gazebo_ros_pkgs`.

---

## Architecture (target)

```
 "put the red cube in the bin"
            │
   ┌────────▼─────────┐  validated JSON   ┌──────────────────────┐
   │  llm_commander   │──────────────────►│  pick_place_server   │  ROS 2 action
   │ (LLM + fallback) │   PickPlace goal  │  (MoveIt 2 planning) │  /pick_place
   └────────▲─────────┘                   └──────────┬───────────┘
            │ /detected_objects                      │ joint trajectories
   ┌────────┴─────────┐                   ┌──────────▼───────────┐
   │  object_detector │◄── RGB + depth ───│  Gazebo Harmonic     │
   │  (OpenCV → 3D)   │    camera_info    │  UR5e + table + cubes│
   └──────────────────┘   via ros_gz_bridge└──────────────────────┘
```

Packages in `src/`:

| Package | Language | What it does |
|---|---|---|
| `pick_place_interfaces` | CMake (msgs) | `DetectedObject.msg`, `DetectedObjectArray.msg`, `PickPlace.action` |
| `pick_place_bringup` | Python | Launch files, Gazebo world, cubes, camera, bridge config |
| `object_detector` | Python | Finds cubes by colour, turns pixel + depth into a 3D pose in `base_link` |
| `pick_place_server` | Python | Action server: approach, grasp, lift, move, release, using MoveIt 2 |
| `llm_commander` | Python | Text → structured command → check against detected objects → action goal |

---

## Milestone 0: Environment (half a day)

**Build:** the Docker container from this repo, opened in the browser desktop (noVNC).

**Steps**
1. Docker Desktop → Settings → Resources: memory **8 GB**, CPUs **6**.
2. `docker compose build` (first build downloads several GB).
3. `docker compose up -d`, then open http://localhost:6080/vnc.html.
4. `docker compose exec dev bash`, then try `ros2 run demo_nodes_cpp talker` in one terminal
   and `ros2 run demo_nodes_py listener` in another.
5. Run `ros2 node list`, `ros2 topic list`, `ros2 topic echo /chatter`, `rqt_graph`.
6. `git init`, first commit.

**Learn:** nodes, topics, publishers and subscribers, DDS discovery, workspaces and overlays,
`colcon build`, `source install/setup.bash`.

**Done when:** talker and listener talk, and you can explain what `source` does.

**Interview questions**
- What is the difference between a topic, a service and an action? When do you use each?
- What is DDS, and why does ROS 2 use it instead of a ROS 1 style master?
- What is an underlay and an overlay?

---

## Milestone 1: Arm moving in Gazebo with MoveIt 2 (1 to 2 days)

**Build:** launch the UR5e in Gazebo with ros2_control and plan moves in RViz:
`ros2 launch ur_simulation_gz ur_sim_moveit.launch.py ur_type:=ur5e`

Then write your **first own node**: a short Python script that sends the arm to a named
pose (e.g. "home") through MoveIt (`moveit_py`).

**Learn:** URDF and xacro, TF2 frames (`base_link`, `tool0`), `robot_state_publisher`,
ros2_control (hardware interface, controller manager, `joint_trajectory_controller`),
the MoveIt planning pipeline (OMPL, planning scene, collision checking).

**Done when:** your script moves the arm in Gazebo, and you can draw the TF tree from memory.

**Interview questions**
- What does ros2_control do? What is the difference between a hardware interface and a controller?
- How does MoveIt know where obstacles are?
- What is inverse kinematics? What happens when there is no IK solution?

---

## Milestone 2: Scene and camera (1 day)

**Build:** package `pick_place_bringup` with a Gazebo world: a table, three coloured cubes
(red, green, blue), a bin, and an RGB-D camera above the table. Bridge the camera topics into
ROS 2 with `ros_gz_bridge`. Add the table to the MoveIt planning scene as a collision object.

**Learn:** SDF vs URDF, Gazebo sensors and plugins, `ros_gz_bridge`, `sensor_msgs/Image`,
`CameraInfo`, QoS (why camera topics use best-effort), static transforms.

**Done when:** you can see the camera image in RViz, and planning avoids the table.

**Interview questions**
- What is QoS in ROS 2? What happens if a publisher is best-effort and a subscriber is reliable?
- How do you publish a fixed transform between the camera and the robot base?

---

## Milestone 3: Perception (2 days)

**Build:** package `object_detector`.
1. OpenCV HSV threshold → contours → pixel centre of each cube.
2. Read depth at that pixel → back-project with the camera intrinsics
   (`X = (u - cx) * Z / fx`, `Y = (v - cy) * Z / fy`).
3. Transform the point from the camera frame into `base_link` with TF2.
4. Publish `DetectedObjectArray` (colour, pose, confidence).

Keep the maths in **pure functions** (no ROS imports) so pytest can test them without a robot.

*Optional stretch:* swap HSV for a small YOLO model, and compare speed and accuracy.

**Learn:** `cv_bridge`, the pinhole camera model, message synchronisation
(`message_filters`), TF2 lookups and timing (`lookupTransform` at an image timestamp).

**Done when:** the published cube positions match their Gazebo positions to within about 1 cm.

**Interview questions**
- How do you turn a pixel and a depth value into a 3D point?
- Why might a TF lookup fail, and what do you do about it?
- Why choose classical CV over a neural network here, and when would you switch?

---

## Milestone 4: Pick and place action server (2 to 3 days, the hardest part)

**Build:** `PickPlace.action` (goal: object id + place location; feedback: current stage;
result: success + message) and the `pick_place_server` node:

pre-grasp above the cube → straight move down → **grasp** → lift → move above the bin → release.

**Grasping in simulation:** finger-friction grasps in Gazebo are unreliable, so use a
**suction-style gripper**. Gazebo's `DetachableJoint` plugin attaches the cube to `tool0`
on command. Say this plainly in the README; it is a normal simulation shortcut.

**Learn:** custom interfaces (`rosidl`), action servers (goal, feedback, result, cancel),
Cartesian paths in MoveIt, executors and callback groups (why a blocking call inside a
callback can deadlock).

**Done when:** `ros2 action send_goal /pick_place ...` picks the red cube and drops it in the
bin, 9 out of 10 times.

**Interview questions**
- What happens in your server if the goal is cancelled halfway?
- What is a MultiThreadedExecutor, and why did you need one (or not)?
- How would this change on a real arm with a real gripper?

---

## Milestone 5: Language commands (1 to 2 days)

**Build:** package `llm_commander`.
1. The LLM gets the sentence plus the list of objects the camera currently sees, and must
   return **JSON that matches a fixed schema**, e.g.
   `{"action": "pick_place", "object_color": "red", "place": "bin"}`.
2. **Validate** the JSON before anything moves: does the object exist? Is the place known?
   If not, reject it and explain why. The LLM never sends motion commands directly.
3. A **rule-based fallback parser** (regex) works with no API key. CI and tests use it.
4. Send the validated command as a `PickPlace` goal and print the feedback.

**Learn:** action clients, structured output from LLMs, input validation as a safety layer,
keeping secrets out of the repo (`.env`, never committed).

**Done when:** "grab the blue one and drop it in the bin" works, and
"pick the purple cube" is refused with a clear message.

**Interview questions**
- How do you stop an LLM from commanding something unsafe?
- What happens if the network or the API is down?
- How would you measure how often the parser gets commands right?

---

## Milestone 6: Tests, Docker, CI (1 to 2 days)

**Build**
- **pytest unit tests:** colour detection on saved test images, pixel-to-3D maths,
  command validation, fallback parser.
- **One `launch_testing` integration test:** start `object_detector` with a recorded image
  and check that it publishes the right objects.
- **GitHub Actions:** build the workspace in the `ros:jazzy` container, run `colcon test`,
  and show results. Add the CI badge to the README.
- **README:** demo GIF, architecture diagram, how to run, known limitations.

**Learn:** test pyramid (unit vs integration vs simulation), `colcon test` and
`colcon test-result`, CI caching, why the slow Gazebo tests are not in CI.

**Done when:** a pull request shows a green CI check.

**Interview questions**
- What do you test without the simulator, and why?
- How does your CI pipeline work, step by step?

---

## After it's done

- Record a 30 to 60 second demo video (sentence typed → arm picks the cube).
- Write the CV entry (Projects section), for example:
  *Language-commanded robotic pick and place (simulation), ROS 2 Jazzy, MoveIt 2, Gazebo,
  OpenCV, LLM, Docker, GitHub Actions: built a perception → planning → action pipeline for a
  simulated UR5e; LLM output validated against detected objects before execution; pytest +
  launch_testing in CI. github.com/…*
- Revise from `notes.md` and the interview questions above.
