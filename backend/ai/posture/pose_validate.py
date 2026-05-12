#!/usr/bin/env python3
import json
import sys


COMMON_REQUIRED = [
    "nose",
    "left_shoulder",
    "right_shoulder",
    "left_hip",
    "right_hip",
    "left_knee",
    "right_knee",
    "left_ankle",
    "right_ankle",
]

FRONT_REQUIRED = COMMON_REQUIRED
SIDE_REQUIRED = [
    "nose",
    "left_shoulder",
    "left_hip",
    "left_knee",
    "left_ankle",
]


def fail(message, detail=None):
    print(json.dumps({
        "success": False,
        "message": message,
        "detail": detail or {},
    }, ensure_ascii=False))
    sys.exit(0)


def ok(data):
    print(json.dumps({
        "success": True,
        "data": data,
    }, ensure_ascii=False))
    sys.exit(0)


def load_pose(image_path, label, view):
    try:
        import cv2
        import mediapipe as mp
    except Exception as exc:
        fail("AI 姿态识别依赖未安装，请先安装 mediapipe 和 opencv-python", {
            "missing_dependency": str(exc),
            "image": label,
        })

    image = cv2.imread(image_path)
    if image is None:
        fail(f"{label}照片无法读取，请重新上传清晰图片", {"image": label})

    image_rgb = cv2.cvtColor(image, cv2.COLOR_BGR2RGB)
    pose = mp.solutions.pose.Pose(
        static_image_mode=True,
        model_complexity=1,
        enable_segmentation=False,
        min_detection_confidence=0.5,
    )

    result = pose.process(image_rgb)
    pose.close()
    if not result.pose_landmarks:
        fail(f"{label}照片未检测到人体，请上传完整站姿照片", {"image": label})

    names = {
        "nose": 0,
        "left_eye": 2,
        "right_eye": 5,
        "left_ear": 7,
        "right_ear": 8,
        "left_shoulder": 11,
        "right_shoulder": 12,
        "left_elbow": 13,
        "right_elbow": 14,
        "left_wrist": 15,
        "right_wrist": 16,
        "left_hip": 23,
        "right_hip": 24,
        "left_knee": 25,
        "right_knee": 26,
        "left_ankle": 27,
        "right_ankle": 28,
    }
    landmarks = result.pose_landmarks.landmark
    points = {}
    required = FRONT_REQUIRED if view == "front" else SIDE_REQUIRED
    visible_required = 0
    visibility_sum = 0.0

    for name, idx in names.items():
        lm = landmarks[idx]
        item = {
            "x": lm.x,
            "y": lm.y,
            "z": lm.z,
            "visibility": lm.visibility,
        }
        points[name] = item
        if name in required:
            visibility_sum += lm.visibility
            if lm.visibility >= 0.45:
                visible_required += 1

    avg_visibility = visibility_sum / len(required)
    body_height = abs(points["nose"]["y"] - max(points["left_ankle"]["y"], points["right_ankle"]["y"]))
    shoulder_width = abs(points["left_shoulder"]["x"] - points["right_shoulder"]["x"])
    hip_width = abs(points["left_hip"]["x"] - points["right_hip"]["x"])

    min_visible = 7 if view == "front" else 4
    min_avg_visibility = 0.52 if view == "front" else 0.45
    if visible_required < min_visible or avg_visibility < min_avg_visibility:
        fail(f"{label}照片人体关键点不足，请上传光线清晰、无遮挡的完整站姿照", {
            "image": label,
            "visible_required": visible_required,
            "avg_visibility": round(avg_visibility, 3),
        })

    if body_height < 0.38:
        fail(f"{label}照片更像半身/头像照，请上传包含头部到脚踝的完整站姿照", {
            "image": label,
            "body_height": round(body_height, 3),
        })

    if view == "front" and shoulder_width < 0.08:
        fail("正面照片看起来更像侧面照，请上传面对镜头的完整正面站姿照", {
            "image": label,
            "shoulder_width": round(shoulder_width, 3),
            "hip_width": round(hip_width, 3),
        })

    return {
        "label": label,
        "avg_visibility": round(avg_visibility, 3),
        "visible_required": visible_required,
        "body_height": round(body_height, 3),
        "shoulder_width": round(shoulder_width, 3),
        "hip_width": round(hip_width, 3),
        "points": points,
    }


def classify_pair(front, side):
    side_narrowness = side["shoulder_width"]

    warnings = []
    if side_narrowness > front["shoulder_width"] * 0.9:
        fail("侧面照片看起来更像正面照，请上传侧身 90° 的完整站姿照", {
            "front_shoulder_width": front["shoulder_width"],
            "side_shoulder_width": side_narrowness,
        })

    return {
        "front_ratio": round(front["shoulder_width"] / max(front["hip_width"], 0.001), 3),
        "side_narrowness": round(side_narrowness, 3),
        "warnings": warnings,
    }


def main():
    if len(sys.argv) != 3:
        fail("缺少正面照或侧面照路径")

    front = load_pose(sys.argv[1], "正面", "front")
    side = load_pose(sys.argv[2], "侧面", "side")
    pair = classify_pair(front, side)

    ok({
        "front": {k: v for k, v in front.items() if k != "points"},
        "side": {k: v for k, v in side.items() if k != "points"},
        "quality": pair,
    })


if __name__ == "__main__":
    try:
        main()
    except Exception as exc:
        fail("AI 姿态识别服务异常，请稍后重试", {"error": str(exc)})
