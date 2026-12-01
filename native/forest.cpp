#include "forest.hpp"

#include <algorithm>
#include <cmath>
#include <vector>

namespace forest {
namespace {
double smooth(double from, double to, double value) {
    const double t = std::clamp((value - from) / (to - from), 0.0, 1.0);
    return t * t * (3.0 - 2.0 * t);
}

double ridge(Point point, Point center, Point spread, double height) {
    const double x = (point.x - center.x) / spread.x;
    const double z = (point.z - center.z) / spread.z;
    return height * std::exp(-x * x - z * z);
}

GroundSample sample(Point point) {
    const auto road = nearest_road(point);
    const double mountain_base = ridge(point, {12, 226}, {74, 115}, 95)
        + ridge(point, {85, 176}, {39, 67}, 66)
        + ridge(point, {-117, 271}, {60, 73}, 110)
        + ridge(point, {119, 324}, {62, 91}, 121)
        - ridge(point, {-55, 215}, {37, 68}, 55)
        - ridge(point, {25, 101}, {80, 39}, 38);
    const double broken_rock = std::sin(point.x * 0.096 + point.z * 0.019) * 8.0
        + std::sin(point.z * 0.121 - point.x * 0.061) * 5.9
        + std::sin(point.x * 0.24 + point.z * 0.175) * 2.1;
    const double foothills = std::max(mountain_base + broken_rock, -6.0);
    const double natural = foothills * smooth(43, 132, point.z) - 0.065;
    double height = std::lerp(road.elevation - 0.065, natural, smooth(5.2, 39.0, road.distance));

    // The summit has a graded apron and a level strip through the end of the takeoff roll.
    const double outside_x = std::max({22.0 - point.x, point.x - 60.0, 0.0});
    const double outside_z = std::max({299.5 - point.z, point.z - 437.0, 0.0});
    const double apron = std::hypot(outside_x, outside_z);
    height = std::lerp(airfield_elevation - 0.065, height, smooth(0.0, 16.0, apron));
    return {height, road.distance};
}
}

RoadSample nearest_road(Point point) {
    RoadSample nearest{10000.0, 0.0};
    const auto measure = [&](int first, int second) {
        const auto a = nodes[first], b = nodes[second];
        const double vx = b.x - a.x, vz = b.z - a.z;
        const double t = std::clamp(((point.x - a.x) * vx + (point.z - a.z) * vz) / (vx * vx + vz * vz), 0.0, 1.0);
        const double distance = std::hypot(point.x - a.x - vx * t, point.z - a.z - vz * t);
        if (distance < nearest.distance) {
            nearest = {distance, std::lerp(elevation[first], elevation[second], t)};
        }
    };
    for (int index = 1; index < route_size; ++index) {
        measure(index - 1, index);
    }
    for (auto [first, second] : branches) {
        measure(first, second);
    }
    return nearest;
}

std::span<const GroundSample> terrain() {
    static const auto samples = [] {
        std::vector<GroundSample> grid;
        grid.reserve(terrain_width * terrain_depth);
        for (int z = 0; z < terrain_depth; ++z) {
            for (int x = 0; x < terrain_width; ++x) {
                grid.push_back(sample({terrain_origin.x + x * terrain_step, terrain_origin.z + z * terrain_step}));
            }
        }
        return grid;
    }();
    return samples;
}

double ground_height(Point point) {
    const auto grid = terrain();
    const double x = std::clamp((point.x - terrain_origin.x) / terrain_step, 0.0, terrain_width - 1.0);
    const double z = std::clamp((point.z - terrain_origin.z) / terrain_step, 0.0, terrain_depth - 1.0);
    const int column = std::min(static_cast<int>(x), terrain_width - 2);
    const int row = std::min(static_cast<int>(z), terrain_depth - 2);
    const double u = x - column, v = z - row;
    const int index = row * terrain_width + column;
    const double a = grid[index].height, b = grid[index + 1].height;
    const double c = grid[index + terrain_width].height, d = grid[index + terrain_width + 1].height;
    return u + v <= 1.0 ? a + (b - a) * u + (c - a) * v : d + (c - d) * (1.0 - u) + (b - d) * (1.0 - v);
}
}
