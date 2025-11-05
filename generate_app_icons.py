#!/usr/bin/env python3
"""
App Icon Generator for News Scheduler
Generates all required iOS app icon sizes with a newspaper + clock design
"""

from PIL import Image, ImageDraw
import os

# Icon sizes needed for iOS (based on Contents.json)
ICON_SIZES = {
    # iPhone
    'iphone-20@2x': 40,
    'iphone-20@3x': 60,
    'iphone-29@2x': 58,
    'iphone-29@3x': 87,
    'iphone-40@2x': 80,
    'iphone-40@3x': 120,
    'iphone-60@2x': 120,
    'iphone-60@3x': 180,

    # iPad
    'ipad-20@1x': 20,
    'ipad-20@2x': 40,
    'ipad-29@1x': 29,
    'ipad-29@2x': 58,
    'ipad-40@1x': 40,
    'ipad-40@2x': 80,
    'ipad-76@2x': 152,
    'ipad-83.5@2x': 167,

    # App Store
    'ios-marketing': 1024,
}

def draw_newspaper_icon(draw, size, color):
    """Draw a simple newspaper icon"""
    margin = size * 0.15
    width = size - (margin * 2)
    height = width * 0.75

    # Paper outline
    paper_left = margin
    paper_top = margin + (size - height - margin * 2) / 2
    paper_right = margin + width
    paper_bottom = paper_top + height

    # Draw paper rectangle with rounded corners
    radius = size * 0.08
    draw.rounded_rectangle(
        [paper_left, paper_top, paper_right, paper_bottom],
        radius=radius,
        fill=color,
        outline=None
    )

    # Draw lines representing text (in white)
    line_color = 'white'
    line_margin = size * 0.1
    line_spacing = size * 0.08
    line_width = max(2, int(size * 0.015))

    # Headline (thick line)
    headline_y = paper_top + line_margin
    draw.rectangle(
        [paper_left + line_margin, headline_y,
         paper_right - line_margin, headline_y + line_width * 2],
        fill=line_color
    )

    # Body lines (thinner)
    for i in range(4):
        y = headline_y + (i + 2) * line_spacing
        if y + line_width < paper_bottom - line_margin:
            draw.rectangle(
                [paper_left + line_margin, y,
                 paper_right - line_margin, y + line_width],
                fill=line_color
            )

def draw_clock_badge(draw, size, bg_color, fg_color):
    """Draw a small clock badge in the corner"""
    badge_size = size * 0.35
    badge_margin = size * 0.05

    # Position in bottom-right
    badge_x = size - badge_size - badge_margin
    badge_y = size - badge_size - badge_margin

    # Draw circle background
    draw.ellipse(
        [badge_x, badge_y, badge_x + badge_size, badge_y + badge_size],
        fill=bg_color,
        outline=None
    )

    # Draw clock hands
    center_x = badge_x + badge_size / 2
    center_y = badge_y + badge_size / 2
    hand_width = max(2, int(badge_size * 0.06))

    # Hour hand (pointing to 10)
    hour_length = badge_size * 0.25
    draw.line(
        [center_x, center_y, center_x - hour_length * 0.5, center_y - hour_length * 0.7],
        fill=fg_color,
        width=hand_width
    )

    # Minute hand (pointing to 2)
    minute_length = badge_size * 0.35
    draw.line(
        [center_x, center_y, center_x + minute_length * 0.7, center_y - minute_length * 0.5],
        fill=fg_color,
        width=hand_width
    )

    # Center dot
    dot_size = badge_size * 0.08
    draw.ellipse(
        [center_x - dot_size, center_y - dot_size,
         center_x + dot_size, center_y + dot_size],
        fill=fg_color
    )

def create_app_icon(size):
    """Create a single app icon at the specified size"""
    # Create image with gradient background
    img = Image.new('RGB', (size, size), color='white')
    draw = ImageDraw.Draw(img)

    # Gradient background (blue theme matching app's accent color)
    for y in range(size):
        # Gradient from lighter blue to deeper blue
        ratio = y / size
        r = int(0 + (50 - 0) * ratio)
        g = int(120 + (150 - 120) * ratio)
        b = int(255 + (255 - 255) * ratio)
        draw.line([(0, y), (size, y)], fill=(r, g, b))

    # Draw newspaper icon
    newspaper_color = (255, 255, 255, 230)  # White with slight transparency
    draw_newspaper_icon(draw, size, newspaper_color)

    # Draw clock badge
    clock_bg = (255, 200, 0)  # Yellow/gold
    clock_fg = (50, 50, 50)   # Dark gray
    draw_clock_badge(draw, size, clock_bg, clock_fg)

    return img

def generate_all_icons(output_dir):
    """Generate all required icon sizes"""
    os.makedirs(output_dir, exist_ok=True)

    print("Generating app icons...")
    print(f"Output directory: {output_dir}")
    print()

    for name, size in ICON_SIZES.items():
        filename = f"{name}.png"
        filepath = os.path.join(output_dir, filename)

        print(f"Creating {filename} ({size}x{size})...")
        icon = create_app_icon(size)
        icon.save(filepath, 'PNG')

    print()
    print(f"✅ Successfully generated {len(ICON_SIZES)} icon files!")
    print()
    print("Next steps:")
    print("1. Open Xcode and navigate to NewsScheduler/Resources/Assets.xcassets/AppIcon.appiconset")
    print("2. Drag and drop the generated PNG files into the appropriate slots")
    print("3. Or manually copy them to the AppIcon.appiconset folder")

if __name__ == '__main__':
    # Output to the AppIcon.appiconset directory
    output_dir = os.path.join(
        os.path.dirname(__file__),
        'NewsScheduler',
        'Resources',
        'Assets.xcassets',
        'AppIcon.appiconset'
    )

    generate_all_icons(output_dir)
