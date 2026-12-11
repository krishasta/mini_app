import math
from PIL import Image, ImageDraw, ImageFilter
import os

def create_minnie_logo(size=512):
    # Create image with high resolution for downsampling (anti-aliasing)
    supersample = 4
    canvas_size = size * supersample
    img = Image.new("RGBA", (canvas_size, canvas_size), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)

    # 1. Background rounded rect or circle with subtle dark slate radial gradient
    center_x = canvas_size / 2.0
    center_y = canvas_size / 2.0
    corner_r = int(canvas_size * 0.22)

    # Draw rounded background
    bg_color_dark = (11, 17, 30, 255) # #0B111E
    draw.rounded_rectangle([0, 0, canvas_size, canvas_size], radius=corner_r, fill=bg_color_dark)

    # Add outer subtle glowing emerald border
    border_w = max(4, int(canvas_size * 0.025))
    draw.rounded_rectangle(
        [border_w, border_w, canvas_size - border_w, canvas_size - border_w],
        radius=corner_r - border_w,
        outline=(56, 225, 176, 180), # #38E1B0
        width=border_w
    )

    # Radial ambient emerald glow in center
    glow_img = Image.new("RGBA", (canvas_size, canvas_size), (0, 0, 0, 0))
    glow_draw = ImageDraw.Draw(glow_img)
    glow_radius = int(canvas_size * 0.35)
    glow_draw.ellipse(
        [center_x - glow_radius, center_y - glow_radius, center_x + glow_radius, center_y + glow_radius],
        fill=(27, 154, 104, 120)
    )
    glow_img = glow_img.filter(ImageFilter.GaussianBlur(radius=int(canvas_size * 0.15)))
    img.alpha_composite(glow_img)

    draw = ImageDraw.Draw(img)

    # 2. Draw Faceted Gem Logo
    outer_radius = canvas_size * 0.34
    inner_radius = canvas_size * 0.18
    stroke_w = max(4, int(canvas_size * 0.028))

    # Inner Hexagon
    inner_points = 6
    inner_vertices = []
    for i in range(inner_points):
        angle = (i * 2.0 * math.pi / inner_points) - (math.pi / 2.0)
        x = center_x + inner_radius * math.cos(angle)
        y = center_y + inner_radius * math.sin(angle)
        inner_vertices.append((x, y))

    # Fill Inner Hexagon with vibrant Emerald
    draw.polygon(inner_vertices, fill=(27, 154, 104, 255)) # #1B9A68

    # Outer Dodecagon (12 points)
    outer_points = 12
    outer_vertices = []
    for i in range(outer_points):
        angle = (i * 2.0 * math.pi / outer_points) - (math.pi / 2.0)
        x = center_x + outer_radius * math.cos(angle)
        y = center_y + outer_radius * math.sin(angle)
        outer_vertices.append((x, y))

    # Draw Facet struts (lines)
    line_color = (255, 255, 255, 255)
    cyan_strut_color = (56, 225, 176, 255)

    for i in range(inner_points):
        inner_pt = inner_vertices[i]
        outer_pt_primary = outer_vertices[(i * 2) % outer_points]
        outer_pt_prev = outer_vertices[(i * 2 - 1 + outer_points) % outer_points]
        outer_pt_next = outer_vertices[(i * 2 + 1) % outer_points]

        draw.line([inner_pt, outer_pt_primary], fill=cyan_strut_color, width=stroke_w)
        draw.line([inner_pt, outer_pt_prev], fill=cyan_strut_color, width=int(stroke_w * 0.85))
        draw.line([inner_pt, outer_pt_next], fill=cyan_strut_color, width=int(stroke_w * 0.85))

    # Draw Outer Dodecagon Outline
    draw.polygon(outer_vertices, outline=line_color, width=stroke_w)
    # Draw Inner Hexagon Outline
    draw.polygon(inner_vertices, outline=line_color, width=stroke_w)

    # Downsample with high quality Lanczos filter
    final_img = img.resize((size, size), Image.Resampling.LANCZOS)
    return final_img

def create_minnie_foreground(size=512):
    # Foreground specifically sized for Android Adaptive Icon (center 66% safe zone)
    supersample = 4
    canvas_size = size * supersample
    img = Image.new("RGBA", (canvas_size, canvas_size), (0, 0, 0, 0))
    center_x = canvas_size / 2.0
    center_y = canvas_size / 2.0

    # Glow
    glow_img = Image.new("RGBA", (canvas_size, canvas_size), (0, 0, 0, 0))
    glow_draw = ImageDraw.Draw(glow_img)
    glow_radius = int(canvas_size * 0.28)
    glow_draw.ellipse(
        [center_x - glow_radius, center_y - glow_radius, center_x + glow_radius, center_y + glow_radius],
        fill=(27, 154, 104, 150)
    )
    glow_img = glow_img.filter(ImageFilter.GaussianBlur(radius=int(canvas_size * 0.12)))
    img.alpha_composite(glow_img)

    draw = ImageDraw.Draw(img)

    # 2. Draw Faceted Gem Logo scaled to safe zone
    outer_radius = canvas_size * 0.27
    inner_radius = canvas_size * 0.14
    stroke_w = max(4, int(canvas_size * 0.024))

    # Inner Hexagon
    inner_points = 6
    inner_vertices = []
    for i in range(inner_points):
        angle = (i * 2.0 * math.pi / inner_points) - (math.pi / 2.0)
        x = center_x + inner_radius * math.cos(angle)
        y = center_y + inner_radius * math.sin(angle)
        inner_vertices.append((x, y))

    # Fill Inner Hexagon with vibrant Emerald
    draw.polygon(inner_vertices, fill=(27, 154, 104, 255)) # #1B9A68

    # Outer Dodecagon (12 points)
    outer_points = 12
    outer_vertices = []
    for i in range(outer_points):
        angle = (i * 2.0 * math.pi / outer_points) - (math.pi / 2.0)
        x = center_x + outer_radius * math.cos(angle)
        y = center_y + outer_radius * math.sin(angle)
        outer_vertices.append((x, y))

    # Draw Facet struts (lines)
    line_color = (255, 255, 255, 255)
    cyan_strut_color = (56, 225, 176, 255)

    for i in range(inner_points):
        inner_pt = inner_vertices[i]
        outer_pt_primary = outer_vertices[(i * 2) % outer_points]
        outer_pt_prev = outer_vertices[(i * 2 - 1 + outer_points) % outer_points]
        outer_pt_next = outer_vertices[(i * 2 + 1) % outer_points]

        draw.line([inner_pt, outer_pt_primary], fill=cyan_strut_color, width=stroke_w)
        draw.line([inner_pt, outer_pt_prev], fill=cyan_strut_color, width=int(stroke_w * 0.85))
        draw.line([inner_pt, outer_pt_next], fill=cyan_strut_color, width=int(stroke_w * 0.85))

    # Draw Outlines
    draw.polygon(outer_vertices, outline=line_color, width=stroke_w)
    draw.polygon(inner_vertices, outline=line_color, width=stroke_w)

    final_img = img.resize((size, size), Image.Resampling.LANCZOS)
    return final_img

def main():
    base_dir = "d:/krish-Cs/mqtt-app/app"

    # Android mipmap icons (standard & round)
    android_sizes = {
        "android/app/src/main/res/mipmap-mdpi/ic_launcher.png": 48,
        "android/app/src/main/res/mipmap-mdpi/ic_launcher_round.png": 48,
        "android/app/src/main/res/mipmap-hdpi/ic_launcher.png": 72,
        "android/app/src/main/res/mipmap-hdpi/ic_launcher_round.png": 72,
        "android/app/src/main/res/mipmap-xhdpi/ic_launcher.png": 96,
        "android/app/src/main/res/mipmap-xhdpi/ic_launcher_round.png": 96,
        "android/app/src/main/res/mipmap-xxhdpi/ic_launcher.png": 144,
        "android/app/src/main/res/mipmap-xxhdpi/ic_launcher_round.png": 144,
        "android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png": 192,
        "android/app/src/main/res/mipmap-xxxhdpi/ic_launcher_round.png": 192,
    }

    # Android foreground icons for adaptive display
    android_foreground_sizes = {
        "android/app/src/main/res/mipmap-mdpi/ic_launcher_foreground.png": 108,
        "android/app/src/main/res/mipmap-hdpi/ic_launcher_foreground.png": 162,
        "android/app/src/main/res/mipmap-xhdpi/ic_launcher_foreground.png": 216,
        "android/app/src/main/res/mipmap-xxhdpi/ic_launcher_foreground.png": 324,
        "android/app/src/main/res/mipmap-xxxhdpi/ic_launcher_foreground.png": 432,
        "android/app/src/main/res/drawable/ic_launcher_foreground.png": 432,
    }

    # Web icons
    web_sizes = {
        "web/icons/Icon-192.png": 192,
        "web/icons/Icon-512.png": 512,
        "web/icons/Icon-maskable-192.png": 192,
        "web/icons/Icon-maskable-512.png": 512,
        "web/favicon.png": 64,
    }

    # iOS icons
    ios_sizes = {
        "ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-1024x1024@1x.png": 1024,
        "ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-20x20@1x.png": 20,
        "ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-20x20@2x.png": 40,
        "ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-20x20@3x.png": 60,
        "ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-29x29@1x.png": 29,
        "ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-29x29@2x.png": 58,
        "ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-29x29@3x.png": 87,
        "ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-40x40@1x.png": 40,
        "ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-40x40@2x.png": 80,
        "ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-40x40@3x.png": 120,
        "ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-60x60@2x.png": 120,
        "ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-60x60@3x.png": 180,
        "ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-76x76@1x.png": 76,
        "ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-76x76@2x.png": 152,
        "ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-83.5x83.5@2x.png": 167,
    }

    all_targets = {**android_sizes, **web_sizes, **ios_sizes}

    for rel_path, size in all_targets.items():
        full_path = os.path.join(base_dir, rel_path)
        os.makedirs(os.path.dirname(full_path), exist_ok=True)
        img = create_minnie_logo(size)
        img.save(full_path, "PNG")
        print(f"Generated: {rel_path} ({size}x{size})")

    for rel_path, size in android_foreground_sizes.items():
        full_path = os.path.join(base_dir, rel_path)
        os.makedirs(os.path.dirname(full_path), exist_ok=True)
        img = create_minnie_foreground(size)
        img.save(full_path, "PNG")
        print(f"Generated Foreground: {rel_path} ({size}x{size})")

if __name__ == "__main__":
    main()
