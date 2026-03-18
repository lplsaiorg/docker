#!/usr/bin/env python3
import cv2
import sys

# 读取图像
img = cv2.imread("/opt/seeking.jpg")
if img is None:
    print("ERROR: Cannot read /opt/seeking.jpg")
    # 创建一个默认的灰色图像
    img = cv2.imread("/opt/seeking.jpg", cv2.IMREAD_UNCHANGED)
    if img is None:
        # 如果还是无法读取，创建一个新的图像
        img = cv2.zeros((480, 640, 3), dtype=cv2.uint8)
        img.fill(128)  # 灰色
        print("Created new default image")
else:
    print(f"Image loaded successfully: shape={img.shape}")

# 保存为JPG格式
success = cv2.imwrite("/opt/seeking.jpg", img, [cv2.IMWRITE_JPEG_QUALITY, 95])
if success:
    print("Successfully saved as JPG format")
    # 复制为lpls.jpg
    import shutil
    shutil.copy("/opt/seeking.jpg", "/opt/lpls.jpg")
    print("Copied to lpls.jpg")
else:
    print("ERROR: Failed to save image")
    sys.exit(1)
