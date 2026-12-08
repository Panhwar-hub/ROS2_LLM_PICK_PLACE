# Development image: ROS 2 Jazzy + MoveIt 2 + Gazebo Harmonic + UR5e,
# with a browser desktop (noVNC) so GUIs work on macOS.
FROM ros:jazzy-ros-base

ENV DEBIAN_FRONTEND=noninteractive
SHELL ["/bin/bash", "-c"]

# ROS packages: desktop tools (RViz, rqt), MoveIt 2, Gazebo bridge, ros2_control, UR arm
RUN apt-get update && apt-get install -y --no-install-recommends \
        ros-jazzy-desktop \
        ros-jazzy-moveit \
        ros-jazzy-moveit-py \
        ros-jazzy-ros-gz \
        ros-jazzy-gz-ros2-control \
        ros-jazzy-ur \
        ros-jazzy-ur-simulation-gz \
        ros-jazzy-cv-bridge \
        python3-opencv \
        python3-pytest \
        python3-colcon-common-extensions \
    && rm -rf /var/lib/apt/lists/*

# Virtual screen + VNC + browser access, and a few handy tools
RUN apt-get update && apt-get install -y --no-install-recommends \
        xvfb x11vnc fluxbox novnc websockify xterm mesa-utils \
        git nano less iputils-ping \
    && rm -rf /var/lib/apt/lists/*

# Every new shell gets ROS, and the workspace overlay once it has been built
RUN echo 'source /opt/ros/jazzy/setup.bash' >> /root/.bashrc \
 && echo '[ -f /ws/install/setup.bash ] && source /ws/install/setup.bash' >> /root/.bashrc \
 && echo 'export DISPLAY=:1' >> /root/.bashrc

# No GPU inside Docker on a Mac: render with Mesa in software.
# Keep ROS 2 discovery inside this container.
ENV LIBGL_ALWAYS_SOFTWARE=1 \
    ROS_AUTOMATIC_DISCOVERY_RANGE=LOCALHOST \
    DISPLAY=:1

COPY docker/entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

WORKDIR /ws
EXPOSE 6080
ENTRYPOINT ["/entrypoint.sh"]
CMD ["sleep", "infinity"]
