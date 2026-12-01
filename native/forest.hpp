#pragma once

#include <array>
#include <span>
#include <utility>

namespace forest {
struct Point { double x = 0; double z = 0; };

// The marked climb comes first. Forestry and service roads share its junctions.
inline constexpr std::array nodes{
    Point{18.4, 4.6}, Point{18.4, 14}, Point{18.4, 39}, Point{18.4, 65},
    Point{19, 86}, Point{8, 106}, Point{-17, 117}, Point{-48, 120},
    Point{-66, 137}, Point{-58, 157}, Point{-27, 169}, Point{8, 179},
    Point{35, 197}, Point{34, 219}, Point{12, 240}, Point{-15, 254},
    Point{-19, 273}, Point{-4, 296}, Point{15, 307}, Point{30, 304},
    Point{47, 87}, Point{69, 105}, Point{58, 133}, Point{32, 145}, Point{7, 138},
    Point{-92, 151}, Point{-102, 178}, Point{-80, 201}, Point{-54, 213}, Point{-29, 205},
    Point{42, 244}, Point{68, 254}, Point{72, 281}, Point{61, 291}, Point{40, 290},
};
inline constexpr std::array elevation{
    0., 0., 0., 0., 1., 4.5, 9., 14., 19., 24., 31., 38.,
    45., 50., 56., 62., 66., 71., 74., 74.,
    3., 7., 12., 17., 23., 23., 29., 34., 39., 40.,
    59., 63., 68., 71., 74.,
};
static_assert(nodes.size() == elevation.size());
inline constexpr int route_size = 20;
inline constexpr std::array branches{
    std::pair{4,20}, std::pair{20,21}, std::pair{21,22}, std::pair{22,23},
    std::pair{23,24}, std::pair{24,10},
    std::pair{8,25}, std::pair{25,26}, std::pair{26,27}, std::pair{27,28},
    std::pair{28,29}, std::pair{29,11},
    std::pair{14,30}, std::pair{30,31}, std::pair{31,32}, std::pair{32,33},
    std::pair{33,34}, std::pair{34,19},
};
inline constexpr Point garage = nodes.front();
inline constexpr Point parking = nodes[route_size - 1];
inline constexpr Point warming_hut_min{25.4, 316.3};
inline constexpr Point warming_hut_max{32.6, 322.1};
inline constexpr std::array service_bays{nodes[2], nodes[10], nodes[16], parking};
inline constexpr double airfield_elevation = elevation[route_size - 1];
inline constexpr Point terrain_origin{-170, -60};
inline constexpr double terrain_step = 2.0;
inline constexpr int terrain_width = 171;
inline constexpr int terrain_depth = 261;

struct RoadSample {
    double distance;
    double elevation;
};

struct GroundSample {
    double height;
    double road_distance;
};

RoadSample nearest_road(Point point);
std::span<const GroundSample> terrain();
double ground_height(Point point);
}
