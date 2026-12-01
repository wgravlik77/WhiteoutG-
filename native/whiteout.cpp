#include "whiteout.hpp"

#include <algorithm>
#include <cmath>
#include <iomanip>
#include <locale>
#include <numbers>
#include <numeric>
#include <sstream>

namespace {
constexpr int all_supplies = 0b111111;
constexpr double flight_attack_start = 8;
constexpr double exploration_flight_length = 12;
constexpr double flight_liftoff = 5.15;
constexpr double ground_acceleration = 5.4;
constexpr double vehicle_scale = 1.12;
constexpr double wheelbase = 2.74 * vehicle_scale;
constexpr double proximity_range = 8.0;
constexpr double monster_sight = 18.0;
constexpr double pounce_landing = 0.47;
constexpr double pounce_duration = 1.18;
constexpr double gate_clearance = 2.72 + 2.275 * (vehicle_scale - 1.0);
constexpr unsigned all_shutters = 0b111;
constexpr int interactive_windows = 9;
constexpr double patrol_period = 88.0;
constexpr double gate_safe_start = 11.0;
constexpr double gate_safe_end = 79.0;
constexpr double minimum_gate_window = 12.0;
constexpr std::array window_x{-7.5, 0.0, 6.75};
constexpr forest::Point garage_gate{18.4, 10.0};
constexpr forest::Point side_door{11.25, 9.0};
constexpr double gate_break_time = 2.9;
constexpr forest::Point breaker_point{8.88, 12.68};
constexpr double light_repair_time = 3.0;
constexpr double pry_duration = 1.95;
constexpr double aggression_interval = 180.0;
constexpr double assault_first_hit = 0.48;
constexpr double assault_hit_spacing = 0.66;
struct MedkitSpot { forest::Point position; double height; };
constexpr std::array medkit_spots{
    MedkitSpot{{-1.54, 6.16}, 0.58}, MedkitSpot{{5.73, -5.57}, 0.88}, MedkitSpot{{9.22, -36.4}, 3.42},
};
constexpr double course_hold_time = 3.5;
constexpr double engine_hold_time = 5.0;
constexpr double throw_windup_time = 0.42;
constexpr double throw_follow_through_time = 0.40;
constexpr double gravity = 9.81;
constexpr double door_rip_at = 0.53;
constexpr double capture_duration = 3.25;
constexpr double rested_temperature = 37.0;
constexpr double freezing_temperature = 32.0;
using PatrolStop = std::pair<double, forest::Point>;
constexpr std::array patrol{
    PatrolStop{0, {18.4, 13.7}}, PatrolStop{5, {30, 15}}, PatrolStop{13, {31, -8}},
    PatrolStop{22, {27, -31}}, PatrolStop{30, {16, -43}}, PatrolStop{42, {-17, -44}},
    PatrolStop{50, {-34, -33}}, PatrolStop{66, {-34, 12}}, PatrolStop{73, {-16, 15}},
    PatrolStop{81, {5, 14}}, PatrolStop{patrol_period, {18.4, 13.7}},
};

double distance(forest::Point a, forest::Point b) {
    return std::hypot(a.x - b.x, a.z - b.z);
}

forest::Point between(forest::Point a, forest::Point b, double t) {
    return {std::lerp(a.x, b.x, t), std::lerp(a.z, b.z, t)};
}

bool outdoors(forest::Point point) {
    const auto within = [point](double left, double right, double back, double front) {
        return point.x >= left && point.x <= right && point.z >= back && point.z <= front;
    };
    return !within(-12.15, 12.15, -39.15, 9.25) && !within(12, 25.15, -6.15, 10.25)
        && !within(-30.15, -12, -29.15, 9.15);
}

bool clear_yard(forest::Point from, forest::Point to) {
    const int samples = std::max(1, static_cast<int>(std::ceil(distance(from, to) / 1.3)));
    for (int step = 1; step <= samples; ++step) {
        if (!outdoors(between(from, to, static_cast<double>(step) / samples))) {
            return false;
        }
    }
    return true;
}

template <std::size_t N>
forest::Point follow_path(const std::array<PatrolStop, N> &path, double time) {
    const auto next = std::ranges::upper_bound(path, time, {}, &PatrolStop::first);
    if (next == path.end()) {
        return path.back().second;
    }
    const auto before = next - 1;
    return between(before->second, next->second, (time - before->first) / (next->first - before->first));
}

}

void Whiteout::reset(int level, unsigned seed) {
    *this = Whiteout{};
    difficulty = static_cast<Difficulty>(std::clamp(level, int(CALM), int(EXPLORATION)));
    if (seed != 0) {
        random.seed(seed);
    }
}

void Whiteout::start(unsigned long long boardable_doors, int camera_door, int cabin_doors) {
    if (stage != LOBBY || players.empty()) {
        return;
    }
    stage = LOCKED;
    combination = std::uniform_int_distribution<int>(1, 15)(random);
    terminal_pin = std::uniform_int_distribution<int>(1000, 9999)(random);
    std::iota(supplies.begin(), supplies.end(), 0);
    std::iota(sources.begin(), sources.end(), 0);
    std::shuffle(road_beats.begin(), road_beats.end(), random);
    std::array<int, 7> roles{0, 1, 2, 3, 4, 5, 6};
    if (join_order.size() > 1) {
        std::shuffle(roles.begin(), roles.begin() + join_order.size(), random);
    }
    for (std::size_t index = 0; index < join_order.size(); ++index) {
        players.at(join_order[index]).role = roles[index];
    }
    vehicle_model = static_cast<VehicleModel>(std::uniform_int_distribution<int>(RANGER_RAPTOR, LAND_CRUISER)(random));
    const std::bitset<64> candidates(boardable_doors);
    std::vector<int> eligible;
    for (int door = 0; door < static_cast<int>(candidates.size()); ++door) {
        if (candidates.test(door) && door != camera_door) {
            eligible.push_back(door);
        }
    }
    if (camera_door >= 0 && camera_door < static_cast<int>(candidates.size()) && candidates.test(camera_door)) {
        barricades.set(camera_door);
    }
    std::shuffle(eligible.begin(), eligible.end(), random);
    const int desired = static_cast<int>(std::lround(std::clamp(cabin_doors, 0, 64) * 0.40));
    const int extra = std::clamp(desired - static_cast<int>(barricades.count()), 0, static_cast<int>(eligible.size()));
    for (int index = 0; index < extra; ++index) {
        barricades.set(eligible[index]);
    }
}

void Whiteout::return_crowbar(int id) {
    if (crowbar_owner == id) {
        crowbar_owner = 0;
        crowbar_position = {-7.24, -5.92};
        crowbar_height = 0.048;
        prying = {};
    }
}
void Whiteout::return_part(Player &player) {
    if (player.carry < 0) {
        return;
    }
    parts[player.carry] = AT_SOURCE;
    player.carry = -1;
}

void Whiteout::drop_part(Player &player, double height) {
    const int part = player.carry;
    dropped_at[part] = player.position;
    dropped_height[part] = height;
    dropped_after_delivery.set(part, parts[part] == UNLOADED);
    parts[part] = ON_GROUND;
    player.carry = -1;
}

int Whiteout::living_count() const {
    return static_cast<int>(std::ranges::count_if(players, [](const auto &entry) { return entry.second.lives > 0; }));
}

void Whiteout::check_survivors() {
    if (stage > LOBBY && stage < WON && !players.empty() && living_count() == 0) {
        stage = LOST;
        ending = OUT_OF_LIVES;
    }
}

int Whiteout::carried_body(int id) const {
    const auto found = std::ranges::find_if(bodies, [id](const auto &entry) { return entry.second.carrier == id; });
    return found == bodies.end() ? 0 : found->first;
}

void Whiteout::release_rescue_items(int id, const Player &player, bool return_kits) {
    if (const int carried = carried_body(id); carried != 0) {
        bodies.at(carried) = {player.position, player.altitude, 0};
    }
    if (return_kits) {
        std::ranges::replace(medkits, id, 0);
    }
}

void Whiteout::lose_life(int id, LifeLoss cause) {
    auto &player = players.at(id);
    if (player.lives <= 0 || stage >= WON) {
        return;
    }
    --player.lives;
    ++player.caught;
    player.life_loss = cause;
    const int seat = player.seat;
    if (seat == 0) {
        brake_lights = false;
    }
    release_rescue_items(id, player, player.lives == 0);
    player.seat = -1;
    player.closet = -1;
    player.aboard = false;
    player.holding_use = false;
    if (crowbar_owner == id) {
        prying = {};
    }
    if (player.lives == 0) {
        const Point position = seat >= 0 ? vehicle_point(2.42 * (seat % 2 == 0 ? 1.0 : -1.0), -0.20) : player.position;
        const double height = seat >= 0 ? forest::ground_height(position) + 0.06 : player.altitude;
        bodies[id] = {position, height, 0};
        return_crowbar(id);
        if (player.carry >= 0) {
            drop_part(player, player.altitude);
        }
        if (map_owner == id) {
            map_owner = navigator(id);
            if (map_owner == 0) {
                const auto survivor = std::ranges::find_if(join_order, [this](int other) { return players.at(other).lives > 0; });
                if (survivor != join_order.end()) {
                    map_owner = *survivor;
                }
            }
        }
    } else {
        player.position = stage == LOCKED ? Point{-8, -4.75} : Point{6, 0};
        player.altitude = 0.0;
        player.temperature = rested_temperature;
        player.safe_until = session_elapsed + 4.0;
    }
    check_survivors();
}

void Whiteout::update_survival(double delta) {
    const double night = std::clamp(session_elapsed / 720.0, 0.0, 1.0);
    for (auto &[id, player] : players) {
        if (player.lives == 0 || id == capture_player || id == pounce.victim || session_elapsed < player.safe_until || player.aboard) {
            continue;
        }
        const Point at = player.seat >= 0 ? vehicle : player.position;
        const bool warming_hut = at.x > forest::warming_hut_min.x && at.x < forest::warming_hut_max.x &&
            at.z > forest::warming_hut_min.z && at.z < forest::warming_hut_max.z;
        const bool inside = warming_hut || !outdoors(at);
        if (inside) {
            const double warming = warming_hut ? 0.105 : (powered ? 0.125 : 0.068);
            player.temperature = std::min(rested_temperature, player.temperature + warming * delta);
        } else {
            const double wind = difficulty == STORM ? 1.24 : (difficulty == CALM ? 0.82 : 1.0);
            const double elevation = std::clamp(forest::ground_height(at) / 75.0, 0.0, 1.0);
            const double shelter = player.seat >= 0 ? 0.10 : 1.0;
            player.temperature = std::max(freezing_temperature, player.temperature -
                0.041 * wind * (1.0 + 0.24 * night + 0.20 * elevation) * shelter * delta);
            if (player.temperature <= freezing_temperature) {
                lose_life(id, FREEZING);
            }
        }
    }
}

void Whiteout::remove(int id) {
    auto found = players.find(id);
    if (found == players.end()) {
        return;
    }
    return_part(found->second);
    return_crowbar(id);
    release_rescue_items(id, found->second, true);
    bodies.erase(id);
    revivals.erase(id);
    if (found->second.seat == 0) {
        brake_lights = false;
    }
    if (id == map_owner) {
        map_owner = found->second.seat >= 0 ? navigator(id) : 0;
    }
    players.erase(found);
    std::erase(join_order, id);
    if (capture_player == id) {
        capture_player = 0;
        capture_scene = -1;
        hunt_mode = RETURNING;
    }
    if (pilot_id == id) {
        const auto next = std::ranges::find_if(join_order, [this](int other) {
            return players.at(other).lives > 0 && players.at(other).aboard;
        });
        pilot_id = next == join_order.end() ? 0 : *next;
    }
    check_survivors();
    check_boarding();
}

int Whiteout::navigator(int excluding) const {
    int passenger = 0;
    int driver = 0;
    int seat = 4;
    for (const auto &[id, player] : players) {
        if (id == excluding || player.lives == 0) {
            continue;
        }
        if (player.seat == 0) {
            driver = id;
        } else if (player.seat > 0 && player.seat < seat) {
            passenger = id;
            seat = player.seat;
        }
    }
    return passenger != 0 ? passenger : driver;
}

int Whiteout::map_reader() const {
    const auto holder = players.find(map_owner);
    if (holder == players.end() || holder->second.lives == 0 || holder->second.closet >= 0 || holder->second.aboard || stage >= FLIGHT) {
        return 0;
    }
    return holder->second.seat >= 0 ? navigator() : map_owner;
}

void Whiteout::share_map_in_car() {
    const auto holder = players.find(map_owner);
    if (holder != players.end() && holder->second.seat >= 0) {
        map_owner = navigator();
    }
}

Whiteout::Feedback Whiteout::use_car(Player &player, int target) {
    if (target == REPAIR_CAR && stage == GARAGE) {
        if (tires < 4) {
            ++tires;
            return CAR_PART;
        }
        fueled = true;
        headlights = true;
        stage = TRANSFER;
        return CAR_READY;
    }
    if (stage < TRANSFER || stage > BOARDING) {
        return UNAVAILABLE;
    }
    if (truck_motion.active || std::abs(speed) > 0.75) {
        return PARK_FIRST;
    }
    if (target == SEAT) {
        if (player.seat >= 0) {
            const bool holder_leaving = map_owner != 0 && &players.at(map_owner) == &player;
            if (player.seat == 0) {
                brake_lights = false;
            }
            player.seat = -1;
            if (holder_leaving && navigator() != 0) {
                map_owner = navigator();
            }
            return OUT;
        }
        if (player.carry >= 0) {
            return HANDS_FULL;
        }
        if (capture_player != 0) {
            return UNAVAILABLE;
        }
        const int capacity = trunk.empty() ? 4 : 2;
        for (int seat = 0; seat < capacity; ++seat) {
            if (std::ranges::none_of(players, [seat](const auto &entry) { return entry.second.seat == seat; })) {
                player.seat = seat;
                share_map_in_car();
                if (seat == 0) {
                    make_noise(ENGINE_NOISE, vehicle, 32.0);
                }
                return seat == 0 ? DRIVER : PASSENGER;
            }
        }
        return SEATS_FULL;
    }
    if (target != TRUNK) {
        return UNAVAILABLE;
    }
    if (distance(vehicle, forest::garage) <= 4.7) {
        if (player.carry < 0) {
            return UNAVAILABLE;
        }
        if (trunk.size() == 2) {
            return TRUNK_FULL;
        }
        if (std::ranges::any_of(players, [](const auto &entry) { return entry.second.seat >= 2; })) {
            return NEED_TWO_SEATS;
        }
        if (trunk.empty()) {
            ++trip;
            road_encounter = false;
        }
        trunk.push_back(player.carry);
        parts[player.carry] = IN_TRUNK;
        player.carry = -1;
        return LOADED;
    }
    if (distance(vehicle, forest::parking) > 9.5) {
        return PARK_FIRST;
    }
    if (player.carry >= 0) {
        return HANDS_FULL;
    }
    if (trunk.empty()) {
        return EMPTY_TRUNK;
    }
    player.carry = trunk.back();
    trunk.pop_back();
    parts[player.carry] = UNLOADED;
    return UNLOADED_PART;
}

void Whiteout::check_boarding() {
    if (stage != BOARDING || living_count() == 0) {
        return;
    }
    if (std::ranges::all_of(players, [](const auto &entry) { return entry.second.lives == 0 || entry.second.aboard; })) {
        stage = FLIGHT;
        flight_time = 0;
        phase = std::uniform_real_distribution<double>(0, 6.28)(random);
        pilot_id = 0;
        for (const int id : join_order) {
            if (players.at(id).lives == 0) {
                continue;
            }
            if (pilot_id == 0) {
                pilot_id = id;
            }
            if (players.at(id).role == 2) {
                pilot_id = id;
                break;
            }
        }
        threat = 0;
    }
}

Whiteout::Feedback Whiteout::use_plane(Player &player) {
    if (stage == BOARDING) {
        player.aboard = !player.aboard;
        check_boarding();
        return player.aboard ? BOARDED : OUT;
    }
    if (stage != TRANSFER || player.carry < 0) {
        return UNAVAILABLE;
    }
    if (parts[player.carry] != UNLOADED) {
        return DELIVER_VIA_CAR;
    }
    parts[player.carry] = INSTALLED;
    player.carry = -1;
    const auto installed = std::ranges::count(parts, INSTALLED);
    if (installed == 6 && difficulty != EXPLORATION) {
        raid_pending = true;
    }
    if (installed == static_cast<int>(parts.size())) {
        stage = BOARDING;
        return PLANE_READY;
    }
    return INSTALLED_PART;
}

Whiteout::Point Whiteout::aim() const {
    const double t = flight_time + phase;
    return {std::sin(t * 1.8) * 0.12 + 0.43, std::sin(t * 2.5) * 0.065 + 0.04};
}

bool Whiteout::flight_attack_active() const {
    return stage == FLIGHT && difficulty != EXPLORATION && recovery_time < 0 && flight_time >= flight_attack_start;
}

Whiteout::Feedback Whiteout::use_rescue(int id, Player &player, int target, int detail) {
    if (target == TAKE_MEDKIT) {
        if (detail < 0 || detail >= static_cast<int>(medkits.size()) || medkits[detail] != 0) {
            return UNAVAILABLE;
        }
        const auto spot = medkit_spots[detail];
        if (distance(player.position, spot.position) > 3.1 || std::abs(player.altitude - spot.height) > 1.8) {
            return UNAVAILABLE;
        }
        medkits[detail] = id;
        return MEDKIT_TAKEN;
    }
    const int carrying = carried_body(id);
    if (target == DROP_BODY) {
        if (carrying == 0) {
            return UNAVAILABLE;
        }
        bodies.at(carrying) = {player.position, player.altitude, 0};
        return BODY_SET_DOWN;
    }
    const auto found = bodies.find(detail);
    if (found == bodies.end() || found->second.carrier != 0 || carrying != 0
        || distance(found->second.position, player.position) > 3.1 || std::abs(found->second.height - player.altitude) > 1.05) {
        return UNAVAILABLE;
    }
    if (player.carry >= 0 || (prying.door >= 0 && crowbar_owner == id)) {
        return HANDS_FULL;
    }
    if (target == CARRY_BODY) {
        found->second.carrier = id;
        return BODY_LIFTED;
    }
    const auto kit = std::ranges::find(medkits, id);
    if (kit == medkits.end()) {
        return NEED_MEDKIT;
    }
    *kit = -1;
    auto &revival = revivals[detail];
    revival.location = found->second;
    ++revival.serial;
    auto &revived = players.at(detail);
    revived.position = revival.location.position;
    revived.altitude = revival.location.height;
    revived.lives = 1;
    revived.temperature = rested_temperature;
    revived.safe_until = session_elapsed + 5.0;
    revived.life_loss = NO_LIFE_LOSS;
    bodies.erase(found);
    return REVIVED;
}

Whiteout::Feedback Whiteout::use(int id, int target, int detail, double yaw, double pitch) {
    const auto found = players.find(id);
    if (found == players.end() || found->second.lives == 0 || stage == LOBBY || stage >= WON) {
        return UNAVAILABLE;
    }
    if (id == capture_player || id == pounce.victim) {
        return UNAVAILABLE;
    }
    Player &player = found->second;
    if (stage == FLIGHT) {
        if (target != SHOT || !player.aboard || !flight_attack_active() || !std::isfinite(yaw) || !std::isfinite(pitch)) {
            return UNAVAILABLE;
        }
        const Point target_aim = aim();
        const double tolerance = 0.096 - static_cast<double>(difficulty) * 0.016;
        const bool hit = std::hypot(yaw - target_aim.x, pitch - target_aim.z) <= tolerance;
        if (!hit) {
            stage = LOST;
            ending = SHOT_MISSED;
            return MISSED;
        }
        recovery_time = living_count() == 1 ? 32.0 : 23.0;
        flight_course = phase < std::numbers::pi ? 0.53 : -0.53;
        return HIT;
    }
    if (target == HEADLIGHTS && player.seat == 0) {
        headlights = !headlights;
        return headlights ? HEADLIGHTS_ON : HEADLIGHTS_OFF;
    }
    if (target == OUTER_GATE && stage >= TRANSFER) {
        return use_gate(player, detail);
    }
    if (target == LEAVE) {
        if (player.closet >= 0) {
            player.closet = -1;
            return OUT;
        }
        if (player.aboard) {
            player.aboard = false;
            return OUT;
        }
        return player.seat >= 0 ? use_car(player, SEAT) : UNAVAILABLE;
    }
    if (player.closet >= 0 || player.seat >= 0 || player.aboard) {
        return UNAVAILABLE;
    }
    if (target >= TAKE_MEDKIT && target <= REVIVE_BODY) {
        return use_rescue(id, player, target, detail);
    }
    const bool carrying_body = carried_body(id) != 0;
    if (carrying_body && (target == SEAT || target == PLANE || target == WARDROBE
        || target == DROP_CROWBAR || (target >= FIRST_PART && target < HEADLIGHTS))) {
        return HANDS_FULL;
    }
    if (target == SHUTTER && stage >= SEARCH && detail >= 0 && detail < interactive_windows) {
        const unsigned bit = 1u << detail;
        if ((shutters & bit) == 0 && breach_window != detail) {
            shutters |= bit;
            return SHUTTER_SECURED;
        }
        if ((shutters & bit) != 0 && (difficulty == EXPLORATION || (bit & all_shutters) == 0)) {
            shutters &= ~bit;
            return SHUTTER_OPENED;
        }
        return UNAVAILABLE;
    }
    if (target == BREAKER && !powered) {
        return begin_repair(breaker_repair, id);
    }
    if (target == REPAIR_HEADLIGHT && broken_light >= 0) {
        return !truck_motion.active && at_service_bay() && std::abs(speed) <= 0.75
            ? begin_repair(headlight_repair, id) : PARK_AT_LIGHT;
    }
    if (target == DECOY && difficulty != EXPLORATION && stage >= SEARCH) {
        if (radio_until > 0 && session_elapsed < radio_until + 17.0) {
            return RADIO_CHARGING;
        }
        radio_point = player.position;
        radio_height = std::clamp(detail * 0.001, -4.0, 100.0);
        radio_pulse = session_elapsed + 2.5;
        radio_until = radio_pulse + 9.0;
        return RADIO_PLACED;
    }
    if (target == TAKE_CROWBAR && crowbar_owner == 0) {
        crowbar_owner = id;
        return CROWBAR_TAKEN;
    }
    if (target == DROP_CROWBAR && crowbar_owner == id && player.carry < 0 && prying.door < 0) {
        crowbar_owner = 0;
        crowbar_position = player.position;
        crowbar_height = std::clamp(detail * 0.001, -4.0, 110.0);
        return CROWBAR_DROPPED;
    }
    if (target == ROOM_DOOR && detail >= 0 && detail < static_cast<int>(room_doors.size())) {
        if (barricades.test(detail)) {
            if (crowbar_owner != id) {
                return NEED_CROWBAR;
            }
            if (player.carry >= 0 || carrying_body) {
                return HANDS_FULL;
            }
            if (prying.door >= 0) {
                return OK;
            }
            prying = {detail, yaw < 0.0 ? -1 : 1, pry_duration, 0.20, player.position, player.altitude};
            return OK;
        }
        if (room_doors.test(detail)) {
            make_noise(DOOR_NOISE, player.position, 17.0);
        }
        room_doors.flip(detail);
        return DOOR_MOVED;
    }
    if (target == STORAGE && stage >= SEARCH && detail >= 0 && detail < static_cast<int>(storage.size())) {
        storage.flip(detail);
        return STORAGE_MOVED;
    }
    if (target == PASSWORD_NOTE && stage >= SEARCH && !note_found && storage.test(19)) {
        note_found = true;
        return NOTE_FOUND;
    }
    if (target == TERMINAL && stage >= SEARCH) {
        if (!powered) {
            return POWER_OUT;
        }
        return terminal_ready ? TERMINAL_READY : TERMINAL_LOCKED;
    }
    if (target == TERMINAL_PIN && stage >= SEARCH) {
        if (!powered) {
            return POWER_OUT;
        }
        if (!note_found || terminal_pin != detail) {
            return BAD_PIN;
        }
        terminal_ready = true;
        return TERMINAL_READY;
    }
    if (target >= 0 && target < 4 && stage == LOCKED && !lock_open) {
        levers ^= 1 << target;
        lock_open = levers == combination;
        return lock_open ? LOCK_OPEN : LEVER_CHANGED;
    }
    if (target == STARTER_KEY && stage == LOCKED && lock_open) {
        stage = SEARCH;
        return GOT_KEY;
    }
    if (target >= GARAGE_KEY && target <= FUEL && stage == SEARCH) {
        if (!storage.test(target - GARAGE_KEY)) {
            return STORAGE_CLOSED;
        }
        const unsigned flag = 1u << (target - GARAGE_KEY);
        if (collected & flag) {
            return UNAVAILABLE;
        }
        collected |= flag;
        if (target == GARAGE_KEY) {
            return GOT_KEY;
        }
        return target == FUEL ? GOT_FUEL : GOT_TIRE;
    }
    if (target == ROUTE_MAP && stage >= SEARCH && stage <= BOARDING && map_owner == 0 && storage.test(18)) {
        map_owner = id;
        return GOT_MAP;
    }
    if (target == GARAGE_DOOR && stage == SEARCH) {
        if (map_owner == 0) {
            return NEED_MAP;
        }
        if (collected != all_supplies) {
            return MISSING_SUPPLIES;
        }
        stage = GARAGE;
        return GARAGE_OPEN;
    }
    if (target == WARDROBE && detail >= 0 && detail < 8) {
        if (std::ranges::any_of(players, [detail](const auto &entry) { return entry.second.closet == detail; })) {
            return CLOSET_FULL;
        }
        player.closet = detail;
        return HIDING;
    }
    if (target >= REPAIR_CAR && target <= SEAT) {
        return use_car(player, target);
    }
    if (target == PLANE) {
        return use_plane(player);
    }
    if (target == DROP && player.carry >= 0) {
        drop_part(player, std::clamp(detail * 0.001, -4.0, 100.0));
        make_noise(DROP_NOISE, player.position, 22.0);
        return DROPPED;
    }
    if (target >= FIRST_PART && target < FIRST_PART + static_cast<int>(parts.size()) && stage == TRANSFER) {
        const int part = target - FIRST_PART;
        if (part == static_cast<int>(parts.size()) - 1 &&
            (std::ranges::count(parts, INSTALLED) < 10 || (difficulty != EXPLORATION && !gate_broken))) {
            return FINAL_PART_LOCKED;
        }
        if (parts[part] == AT_SOURCE && !storage.test(6 + part)) {
            return STORAGE_CLOSED;
        }
        if (parts[part] != AT_SOURCE && parts[part] != ON_GROUND) {
            return UNAVAILABLE;
        }
        if (player.carry >= 0) {
            return HANDS_FULL;
        }
        parts[part] = parts[part] == ON_GROUND && dropped_after_delivery.test(part) ? UNLOADED : CARRIED;
        player.carry = part;
        return OK;
    }
    return UNAVAILABLE;
}

void Whiteout::drive(double delta, int throttle, double turn, bool brake) {
    const double previous_speed = speed;
    const double current_distance = forest::nearest_road(vehicle).distance;
    on_road = current_distance <= 3.7;
    const double sample_gap = 1.4 * vehicle_scale;
    const Point ahead{sample_gap * std::sin(heading), sample_gap * std::cos(heading)};
    const double grade = (forest::ground_height({vehicle.x + ahead.x, vehicle.z + ahead.z})
        - forest::ground_height({vehicle.x - ahead.x, vehicle.z - ahead.z})) / (2.0 * sample_gap);
    const bool driver = std::ranges::any_of(players, [this](const auto &entry) {
        return entry.second.seat == 0 && entry.first != capture_player;
    });
    const double control = driver ? std::clamp(throttle, -1, 1) : 0;
    const double response = control == 0 || brake ? 6.5 : 3.2;
    throttle_response += ((brake ? 0.0 : control) - throttle_response) * std::min(response * delta, 1.0);
    steering += std::clamp((driver ? turn : 0.0) - steering, -3.05 * delta, 3.05 * delta);
    const bool brake_requested = brake || (control != 0 && speed * control < -0.35);
    brake_lights = driver && brake_requested;
    if (brake_requested || control == 0) {
        const double slope_drag = 8.2 * grade * (speed >= 0 ? 1.0 : -1.0);
        const double deceleration = brake_requested ? (on_road ? 9.1 : 7.9) : std::max(0.4, (on_road ? 1.9 : 4.2) + slope_drag);
        speed -= std::clamp(speed, -deceleration * delta, deceleration * delta);
    } else if (throttle_response * control > 0.0) {
        const double desired = control > 0 ? (on_road ? 13.8 : 6.3) : -4.85;
        const double mass_factor = 1.0 + static_cast<double>(trunk.size()) * 0.14;
        const double stagger = hit_cooldown > 2.65 ? 0.45 : 1.0;
        const double torque = (on_road ? 3.9 : 2.75) / mass_factor * std::abs(throttle_response) * stagger;
        const double acceleration = std::clamp(torque - 5.6 * grade * control, 0.25, 5.6);
        speed += std::clamp(desired - speed, -acceleration * delta, acceleration * delta);
    }

    const double grip = on_road ? 1.0 : 0.62;
    const double wheel_angle = steering * 0.57 / (1.0 + std::abs(speed) * 0.08);
    const double turn_amount = speed * std::tan(wheel_angle) / wheelbase * grip * delta;
    const double next_heading = std::remainder(heading - turn_amount, 2 * std::numbers::pi);
    const double direction = heading - turn_amount * 0.5;
    const Point next{vehicle.x + std::sin(direction) * speed * delta, vehicle.z + std::cos(direction) * speed * delta};
    if (can_move_vehicle(next)) {
        vehicle = next;
        heading = next_heading;
        on_road = forest::nearest_road(vehicle).distance <= 3.7;
    } else {
        speed *= -0.22;
    }
    update_suspension(delta, std::clamp((speed - previous_speed) / delta, -14.0, 14.0),
                      std::clamp(turn_amount / delta * speed, -12.0, 12.0));
    if (rear_pitch > 0.0 || rear_pitch_rate > 0.0) {
        rear_pitch_rate += (-29.0 * rear_pitch - 5.7 * rear_pitch_rate) * delta;
        rear_pitch += rear_pitch_rate * delta;
        if (rear_pitch <= 0.0) {
            wheel_velocity[1] += rear_pitch_rate * 0.68;
            wheel_velocity[3] += rear_pitch_rate * 0.68;
            rear_pitch = 0.0;
            rear_pitch_rate = 0.0;
        }
    }
}

bool Whiteout::can_move_vehicle(Point next) const {
    const double next_gate_gap = std::abs(next.z - garage_gate.z);
    if (!gate_broken && gate_time <= 0.0 && next_gate_gap < gate_clearance &&
        next_gate_gap < std::abs(vehicle.z - garage_gate.z)) {
        return false;
    }
    if (next.z < 10.6 && (next.x < 13.4 || next.x > 23.6 || next.z < -4.3 ||
        (next.z > 9.4 && (next.x < 17.0 || next.x > 19.8)))) {
        return false;
    }
    const double next_distance = forest::nearest_road(next).distance;
    return next_distance <= 6.35 || next_distance < forest::nearest_road(vehicle).distance;
}

void Whiteout::launch_vehicle() {
    const double gap = distance(vehicle, monster);
    const Point forward{std::sin(heading), std::cos(heading)};
    const Point away = gap > 0.01 ? Point{(vehicle.x - monster.x) / gap, (vehicle.z - monster.z) / gap} : forward;
    const double ahead = away.x * forward.x + away.z * forward.z;
    const double across = away.x * forward.z - away.z * forward.x;
    const double mass = 1.0 + trunk.size() * 0.14 + (vehicle_model == LAND_CRUISER ? 0.12 : 0.0);
    truck_motion = {};
    rear_pitch = 0.0;
    rear_pitch_rate = 0.0;
    truck_motion.active = true;
    truck_motion.airborne = true;
    truck_motion.altitude = forest::ground_height(vehicle);
    truck_motion.vertical_speed = 6.9 / mass;
    truck_motion.velocity = {forward.x * speed * 0.86 + away.x * 4.7 / mass,
                             forward.z * speed * 0.86 + away.z * 4.7 / mass};
    truck_motion.pitch_rate = -ahead * 0.60 / mass;
    truck_motion.roll_rate = across * 1.05 / mass;
    truck_motion.yaw_rate = across * 0.64 / mass;
    if (broken_light < 0) {
        broken_light = across < 0.0 ? 1 : 0;
    }
    truck_windup = 0.0;
    truck_follow_through = throw_follow_through_time;
    throttle_response = 0.0;
    hit_cooldown = 5.5;
    ++truck_hits;
    ++truck_throws;
}

void Whiteout::lift_rear_axle() {
    const double mass = 1.0 + trunk.size() * 0.14 + (vehicle_model == LAND_CRUISER ? 0.12 : 0.0);
    rear_pitch_rate = 1.53 / mass;
    speed *= 0.96;
    hit_cooldown = 2.85;
    ++rear_strikes;
    ++truck_hits;
}

Whiteout::Point Whiteout::vehicle_point(double across, double along) const {
    return {vehicle.x + std::cos(heading) * across + std::sin(heading) * along,
            vehicle.z - std::sin(heading) * across + std::cos(heading) * along};
}

void Whiteout::advance_truck_throw(double delta) {
    auto &motion = truck_motion;
    const Point next{vehicle.x + motion.velocity.x * delta, vehicle.z + motion.velocity.z * delta};
    if (can_move_vehicle(next)) {
        vehicle = next;
    } else {
        // Resolve components independently so a bank or gate absorbs the normal impulse.
        if (can_move_vehicle({next.x, vehicle.z})) {
            vehicle.x = next.x;
        } else {
            motion.velocity.x *= -0.28;
        }
        if (can_move_vehicle({vehicle.x, next.z})) {
            vehicle.z = next.z;
        } else {
            motion.velocity.z *= -0.28;
        }
        motion.yaw_rate *= 0.7;
    }
    on_road = forest::nearest_road(vehicle).distance <= 3.7;
    heading = std::remainder(heading + motion.yaw_rate * delta, 2 * std::numbers::pi);
    steering = std::lerp(steering, 0.0, std::min(4.2 * delta, 1.0));

    const bool was_airborne = motion.airborne;
    const auto rotate = [delta, was_airborne](double &angle, double &rate, double limit) {
        rate += (was_airborne ? -1.8 * rate : -20.0 * angle - 7.0 * rate) * delta;
        angle = std::clamp(angle + rate * delta, -limit, limit);
    };
    rotate(motion.pitch, motion.pitch_rate, 0.40);
    rotate(motion.roll, motion.roll_rate, 0.58);
    const double ground = forest::ground_height(vehicle);
    const double tire_clearance = vehicle_scale *
        (0.744 * std::abs(std::sin(motion.roll)) + 1.37 * std::abs(std::sin(motion.pitch)));
    const double contact = ground + tire_clearance;
    motion.yaw_rate *= std::exp(-(was_airborne ? 0.65 : 5.2) * delta);
    if (was_airborne) {
        motion.vertical_speed -= gravity * delta;
        motion.altitude += motion.vertical_speed * delta;
    }
    if (!was_airborne || motion.altitude <= contact) {
        motion.altitude = contact;
        const double impact = was_airborne ? std::max(0.0, -motion.vertical_speed) : 0.0;
        if (impact >= 1.5) {
            ++truck_landings;
            motion.velocity.x *= 0.67;
            motion.velocity.z *= 0.67;
            for (std::size_t index = 0; index < wheel_velocity.size(); ++index) {
                const double side = index < 2 ? -1.0 : 1.0;
                const double axle = index % 2 == 0 ? 1.0 : -1.0;
                const double load = std::clamp(0.65 - side * motion.roll + axle * motion.pitch, 0.27, 1.25);
                wheel_travel[index] = std::max(-0.23, wheel_travel[index] - std::min(0.20, impact * 0.052 * load));
                wheel_velocity[index] -= std::min(2.8, impact * 0.56 * load);
            }
        }
        motion.airborne = !motion.bounced && impact > 3.0;
        motion.bounced = motion.bounced || motion.airborne;
        motion.vertical_speed = motion.airborne ? impact * 0.18 : 0.0;
        if (!motion.airborne) {
            const double grip = std::exp(-(on_road ? 3.6 : 5.0) * delta);
            motion.velocity.x *= grip;
            motion.velocity.z *= grip;
        }
    } else {
        motion.airborne = true;
    }
    speed = motion.velocity.x * std::sin(heading) + motion.velocity.z * std::cos(heading);
    if (motion.airborne) {
        for (std::size_t index = 0; index < wheel_travel.size(); ++index) {
            wheel_travel[index] = std::lerp(wheel_travel[index], 0.055, std::min(7.5 * delta, 1.0));
            wheel_velocity[index] *= 0.74;
        }
    } else {
        update_suspension(delta, 0.0, 0.0);
        if (std::hypot(motion.velocity.x, motion.velocity.z) < 0.35 &&
            std::abs(motion.pitch) < 0.02 && std::abs(motion.roll) < 0.02 &&
            std::abs(motion.pitch_rate) < 0.10 && std::abs(motion.roll_rate) < 0.10) {
            motion = {};
            speed = 0.0;
        }
    }
}

void Whiteout::update_suspension(double delta, double acceleration, double cornering) {
    const double movement = std::min(std::abs(speed) / 4.8, 1.0);
    const double forward_x = std::sin(heading);
    const double forward_z = std::cos(heading);
    const auto height_at = [&](double forward, double across) {
        return forest::ground_height({vehicle.x + forward_x * forward + forward_z * across,
                                      vehicle.z + forward_z * forward - forward_x * across});
    };
    const double road_height = height_at(0, 0);
    const double half_track_sample = 0.79 * vehicle_scale;
    const double road_pitch = (height_at(wheelbase * 0.5, 0) - height_at(-wheelbase * 0.5, 0)) / wheelbase;
    const double road_bank = (height_at(0, half_track_sample) - height_at(0, -half_track_sample)) / (2.0 * half_track_sample);
    // Suspension corners are stored in right front, right rear, left front, left rear order.
    constexpr std::array corner_for_seat{2, 0, 3, 1};
    std::array<double, 4> seat_load{};
    int occupants = 0;
    for (const auto &[id, player] : players) {
        if (player.seat >= 0) {
            ++occupants;
            seat_load[corner_for_seat[player.seat]] += 0.006;
        }
    }
    for (std::size_t index = 0; index < wheel_travel.size(); ++index) {
        const double side = (index < 2 ? -0.744 : 0.744) * vehicle_scale;
        const bool front = index % 2 == 0;
        const double axle = (front ? 1.47 : -1.26) * vehicle_scale;
        const Point contact{vehicle.x + forward_x * axle + forward_z * side,
                            vehicle.z + forward_z * axle - forward_x * side};
        const double roughness = forest::nearest_road(contact).distance > 3.7 ? 0.13 : 0.043;
        const double uneven_ground = forest::ground_height(contact) - (road_height + axle * road_pitch + side * road_bank);
        const double ripple = movement * roughness * (0.68 * std::sin(contact.z * 0.87 + contact.x * 0.57) +
            0.32 * std::sin(contact.x * 1.56 - contact.z * 0.73));
        const double cargo = static_cast<double>(trunk.size()) * (front ? 0.005 : 0.025);
        const double sag = (front ? 0.041 : 0.046) + cargo + occupants * 0.003 + seat_load[index];
        const double weight_shift = (front ? 0.015 : -0.015) * acceleration - side * 0.031 * cornering;
        const double target = std::clamp(uneven_ground * 0.72 + ripple - sag + weight_shift, -0.225, 0.12);
        wheel_velocity[index] += ((target - wheel_travel[index]) * 39.0 - 8.4 * wheel_velocity[index]) * delta;
        wheel_travel[index] = std::clamp(wheel_travel[index] + wheel_velocity[index] * delta, -0.23, 0.13);
    }
    const double front = (wheel_travel[0] + wheel_travel[2]) * 0.5;
    const double rear = (wheel_travel[1] + wheel_travel[3]) * 0.5;
    const double right = (wheel_travel[0] + wheel_travel[1]) * 0.5;
    const double left = (wheel_travel[2] + wheel_travel[3]) * 0.5;
    chassis_pitch = std::atan2(rear - front, wheelbase);
    chassis_roll = std::atan2(left - right, 1.488 * vehicle_scale);
}

void Whiteout::tick(double delta, int throttle, double turn, bool brake) {
    if (stage < LOCKED || stage > FLIGHT) {
        return;
    }
    session_elapsed += delta;
    if (stage == FLIGHT) {
        fly(delta);
        return;
    }
    truck_still_time = std::abs(speed) < 0.65 && !truck_motion.active ? truck_still_time + delta : 0.0;
    update_house(delta);
    update_survival(delta);
    update_prying(delta);
    check_boarding();
    update_repairs(delta);
    if (stage >= TRANSFER && stage <= BOARDING) {
        while (delta > 0.001) {
            const double slice = std::min(delta, 0.025);
            if (truck_motion.active) {
                brake_lights = brake;
                advance_truck_throw(slice);
            } else {
                drive(slice, throttle, turn, brake);
            }
            delta -= slice;
        }
    }
}

void Whiteout::update_prying(double delta) {
    if (prying.door < 0) {
        return;
    }
    const Player &player = players.at(crowbar_owner);
    if (player.seat >= 0 || player.closet >= 0 || player.aboard || player.carry >= 0
        || distance(player.position, prying.origin) > 0.95 || std::abs(player.altitude - prying.height) > 0.45) {
        prying = {};
        return;
    }
    if (!player.holding_use) {
        prying.start_grace -= delta;
        if (prying.start_grace <= 0.0) {
            prying = {};
        }
        return;
    }
    prying.start_grace = 0.0;
    prying.remaining -= delta;
    if (prying.remaining <= 0.0) {
        barricades.reset(prying.door);
        broken_barricade = prying.door;
        broken_barricade_side = prying.side;
        make_noise(PRY_NOISE, player.position, 24.0);
        prying = {};
    }
}

void Whiteout::fly(double delta) {
    flight_time += delta;
    if (recovery_time < 0) {
        const bool exploring = difficulty == EXPLORATION;
        if (flight_time >= (exploring ? exploration_flight_length : 29 - difficulty * 3)) {
            stage = exploring ? WON : LOST;
            ending = exploring ? SAFE_FLIGHT : CRASH_WITHOUT_SHOT;
        }
        return;
    }
    const auto pilot = players.find(pilot_id);
    const double steer = pilot == players.end() ? 0.0 : pilot->second.steering_input;
    const double drift = 0.14 * std::sin(flight_time * 1.3 + phase) + 0.055 * std::sin(flight_time * 4.1);
    flight_course = std::clamp(flight_course + (steer * 0.66 + drift) * delta, -1.6, 1.6);
    if (std::abs(flight_course) < 0.22) {
        stable_time = std::min(course_hold_time, stable_time + delta);
    } else {
        stable_time = std::max(0.0, stable_time - delta * 1.2);
    }
    const bool solo = living_count() == 1;
    if (std::ranges::any_of(players, [this, solo](const auto &entry) {
        return entry.second.aboard && entry.second.holding_use && (solo || entry.first != pilot_id);
    })) {
        engine_restart = std::min(engine_hold_time, engine_restart + delta);
    }
    if (engine_restart < engine_hold_time) {
        altitude_loss += (10.8 + 3.0 * std::abs(flight_course)) * delta;
    }
    recovery_time = std::max(0.0, recovery_time - delta);
    if (engine_restart >= engine_hold_time && stable_time >= course_hold_time) {
        stage = WON;
        ending = ESCAPED_AFTER_HIT;
    } else if (recovery_time <= 0.0) {
        stage = LOST;
        ending = CRASH_AFTER_HIT;
    }
}

Whiteout::Feedback Whiteout::begin_repair(Repair &repair, int id) {
    if (repair.actor == 0) {
        repair = {id, 0.0, 0.25};
    }
    return HOLD_REPAIR;
}

bool Whiteout::at_service_bay() const {
    return std::ranges::any_of(forest::service_bays, [this](Point bay) {
        return distance(vehicle, bay) < 8.0;
    });
}

void Whiteout::update_repairs(double delta) {
    const auto advance = [&](Repair &repair, bool can_repair, Point location, double reach, double duration) {
        if (repair.actor == 0) {
            return false;
        }
        const auto actor = players.find(repair.actor);
        if (!can_repair || actor == players.end() || actor->second.lives == 0 || actor->second.seat >= 0 || actor->second.aboard ||
            actor->second.closet >= 0 || distance(actor->second.position, location) > reach) {
            repair = {};
            return false;
        }
        if (actor->second.holding_use) {
            repair.grace = 0.0;
            repair.progress += delta;
            if (repair.progress >= duration) {
                repair = {};
                return true;
            }
        } else {
            repair.grace -= delta;
            if (repair.grace <= 0.0) {
                repair = {};
            }
        }
        return false;
    };
    if (advance(breaker_repair, !powered, breaker_point, 3.0, breaker_step == 0 ? 2.0 : 2.6)) {
        ++breaker_step;
        if (breaker_step == 2) {
            powered = true;
        }
    }
    const Point front{vehicle.x + std::sin(heading) * 2.15 * vehicle_scale,
                      vehicle.z + std::cos(heading) * 2.15 * vehicle_scale};
    if (advance(headlight_repair, broken_light >= 0 && !truck_motion.active && at_service_bay() && std::abs(speed) <= 0.75,
                front, 3.35, light_repair_time)) {
        broken_light = -1;
    }
}

double Whiteout::gate_safe_time() const {
    if (difficulty == EXPLORATION) {
        return 16.0;
    }
    if (hunt_mode != PATROL) {
        return hunt_mode != GATE_RAID && distance(monster, garage_gate) > 18.0 ? 16.0 : 0.0;
    }
    return patrol_time >= gate_safe_start && patrol_time < gate_safe_end ? gate_safe_end - patrol_time : 0.0;
}

bool Whiteout::gate_blocked() const {
    if (std::abs(vehicle.x - 18.4) < 2.4 && std::abs(vehicle.z - 10.0) < gate_clearance) {
        return true;
    }
    return std::ranges::any_of(players, [](const auto &entry) {
        const auto &player = entry.second;
        return player.lives > 0 && player.seat < 0 &&
            std::abs(player.position.x - 18.4) < 2.64 && std::abs(player.position.z - 10.0) < 0.68;
    });
}

Whiteout::Feedback Whiteout::use_gate(const Player &player, int detail) {
    if (player.aboard || player.closet >= 0 || detail < 0 || detail > 3 ||
        (detail == 2 ? player.seat != 0 || distance(vehicle, {18.4, 10}) > 25.0 : player.seat >= 0) ||
        (detail == 3 && !terminal_ready)) {
        return UNAVAILABLE;
    }
    if (gate_broken) {
        return GATE_DESTROYED;
    }
    if (detail >= 2 && !powered) {
        return POWER_OUT;
    }
    if (gate_time > 0) {
        if (gate_blocked()) {
            return GATE_BLOCKED;
        }
        gate_time = 0;
        return GATE_CLOSED;
    }
    if (gate_safe_time() < minimum_gate_window) {
        return GATE_DANGER;
    }
    gate_time = std::min(16.0, gate_safe_time());
    return GATE_OPENED;
}

void Whiteout::update_house(double delta) {
    power_time -= delta;
    if (power_time <= 0) {
        if (powered) {
            breaker_step = 0;
        }
        powered = false;
        power_time += 600.0;
    }
    if (gate_time > 0) {
        gate_time = std::max(gate_blocked() ? 0.15 : 0.0, gate_time - delta);
    }
    if (difficulty != EXPLORATION) {
        if (session_elapsed >= radio_pulse && session_elapsed < radio_until) {
            make_noise(RADIO_NOISE, radio_point, 42.0);
            radio_pulse += 1.45;
        }
        hunt(delta);
    }
}

void Whiteout::make_noise(Noise kind, Point at, double radius) {
    sound = kind;
    sound_point = at;
    sound_radius = radius;
    heard_until = session_elapsed + 6.0;
    ++sound_serial;
}

Whiteout::RoadBeat Whiteout::road_beat() const {
    return trip <= 1 ? EASY_RUN : road_beats[(trip - 2) % road_beats.size()];
}

bool Whiteout::move_monster(Point target, double step) {
    const double gap = distance(monster, target);
    monster = between(monster, target, gap > step ? step / gap : 1.0);
    return gap <= step;
}

Whiteout::Player *Whiteout::outdoor_target(double reach, bool require_sight) {
    Player *nearest = nullptr;
    for (auto &[id, player] : players) {
        const double gap = distance(player.position, monster);
        const bool sees = !require_sight || (player.sight_checked ? player.visible_to_monster : gap <= proximity_range);
        if (player.lives > 0 && session_elapsed >= player.safe_until &&
            player.closet < 0 && player.seat < 0 && !player.aboard && gap <= reach && sees
            && outdoors(player.position) && clear_yard(monster, player.position)) {
            nearest = &player;
            reach = gap;
        }
    }
    return nearest;
}

void Whiteout::patrol_house(double delta) {
    const bool driven = std::ranges::any_of(players, [](const auto &entry) { return entry.second.seat == 0; });
    const auto beat = road_beat();
    const bool loaded = !trunk.empty();
    const bool leaving_nearby = vehicle.z < 42.0 && std::abs(speed) > 2.4 && distance(monster, vehicle) < 28.0;
    const bool hears_engine = driven && vehicle_pursuit_cooldown <= 0.0 && vehicle.z > 12.5 && vehicle.z < 125.0
        && ((trunk.empty() && trip != 1) || beat == ENGINE_CHASE || leaving_nearby || (gate_broken && vehicle.z < 27.0));
    const bool observing = loaded && !road_encounter && vehicle.z < 68.0
        && (beat == ROADSIDE_GLIMPSE || beat == WAITING_IN_FOG);
    const double pace = raid_pending ? 2.5 : ((hears_engine || observing) && hunt_cooldown <= 0.0 ? 2.4 : 1.0 + std::min(aggression, 8) * 0.06);
    patrol_time = std::fmod(patrol_time + delta * pace, patrol_period);
    double patrol_position = patrol_time;
    for (const double start : {73.0, 83.0}) {
        if (patrol_time >= start && patrol_time < start + 4.0) {
            patrol_position = start + std::max(0.0, patrol_time - start - 1.4) * (4.0 / 2.6);
        }
    }
    monster = follow_path(patrol, patrol_position);
    if (raid_pending) {
        if (monster.z >= 12.0 && distance(monster, garage_gate) < 21.0) {
            raid_pending = false;
            hunt_origin = monster;
            hunt_clock = 0.0;
            if (gate_broken) {
                entering_garage = true;
                hunt_mode = OPEN_ENTRY;
                return;
            }
            hunt_mode = GATE_RAID;
            gate_scene = 0.0;
            if (!gate_blocked()) {
                gate_time = 0.0;
            }
        }
        return;
    }
    if (stage < SEARCH || hunt_cooldown > 0.0) {
        return;
    }
    Point heard = sound_point;
    if (!outdoors(heard)) {
        heard.z = heard.z >= -14.0 ? 12.65 : -43.0;
        if (heard.x < -12.15) {
            heard.x = -31.6;
            heard.z = sound_point.z;
        }
    }
    if (heard_serial != sound_serial && session_elapsed < heard_until &&
        !(sound == ENGINE_NOISE && !trunk.empty() && (beat == EASY_RUN || beat == QUIET_RUN)) &&
        distance(monster, sound_point) < sound_radius * (1.0 + std::min(aggression, 8) * 0.065) && clear_yard(monster, heard)) {
        heard_serial = sound_serial;
        investigation = heard;
        investigate_until = session_elapsed + (sound == RADIO_NOISE ? 13.0 : 8.0);
        hunt_mode = INVESTIGATING;
    } else if (observing && distance(monster, {18.4, 28.0}) < 63.0
               && clear_yard(monster, {23.5, 48.0})) {
        roadside_point = beat == ROADSIDE_GLIMPSE ? Point{24.0, 47.0} : Point{13.5, 64.0};
        road_encounter = true;
        hunt_mode = ROADSIDE;
    } else if (hears_engine && distance(monster, vehicle) < 76.0 && clear_yard(monster, vehicle)) {
        hunt_mode = CHASE_CAR;
    } else if ((shutters & all_shutters) != all_shutters && window_time <= 0.0 &&
               patrol_time >= 73.0 && patrol_time < 79.0) {
        for (int window = 0; window < static_cast<int>(window_x.size()); ++window) {
            if ((shutters & (1u << window)) == 0) {
                breach_window = window;
                hunt_mode = WINDOW_ENTRY;
                break;
            }
        }
    } else if (monster.z > 10.5 && (gate_broken || gate_time > 0.0) && distance(monster, garage_gate) < 43.0
               && clear_yard(monster, {garage_gate.x, 12.6})) {
        entering_garage = true;
        hunt_mode = OPEN_ENTRY;
    } else if (monster.z > 10.8 && room_doors.test(0) && distance(monster, side_door) < 8.0) {
        entering_garage = false;
        hunt_mode = OPEN_ENTRY;
    }
    if (hunt_mode != PATROL) {
        hunt_origin = monster;
        hunt_clock = 0.0;
        retreat_trail = {monster};
    }
}

void Whiteout::investigate(double delta) {
    if (raid_pending || session_elapsed >= investigate_until) {
        hunt_mode = RETURNING;
        return;
    }
    if (distance(monster, retreat_trail.back()) > 3.4) {
        retreat_trail.push_back(monster);
    }
    move_monster(investigation, delta * (hunt_clock < 2.0 ? 5.2 : 3.35));
}

void Whiteout::watch_road(double delta) {
    if (raid_pending || hunt_clock > 24.0 || vehicle.z > roadside_point.z + 18.0 ||
        !clear_yard(monster, roadside_point)) {
        hunt_mode = RETURNING;
        return;
    }
    if (distance(monster, retreat_trail.back()) > 3.4) {
        retreat_trail.push_back(monster);
    }
    move_monster(roadside_point, delta * (road_beat() == WAITING_IN_FOG ? 6.8 : 9.1));
}

void Whiteout::pursue(double delta, bool close_target, bool occupied_vehicle) {
    Point target = monster;
    const double level = static_cast<double>(difficulty);
    const bool chasing_vehicle = hunt_mode == CHASE_CAR;
    const double pressure = static_cast<double>(std::min(aggression, 8));
    double pace = (chasing_vehicle ? 9.5 + level * 1.2 : 6.0 + level * 0.65) + pressure * 0.34;
    const double gap = distance(monster, vehicle);
    // Break off a sustained truck attack so the crew can wait for another gate opening.
    const bool stalled_at_gate = std::abs(speed) <= 0.75 && distance(vehicle, garage_gate) < 12.0;
    if (chasing_vehicle && hunt_clock > (stalled_at_gate ? 11.0 : 28.0)) {
        vehicle_pursuit_cooldown = 15.0;
        hunt_mode = RETURNING;
    } else if (!close_target && (raid_pending || (!chasing_vehicle && hunt_clock > 10.0 + pressure * 0.72))) {
        hunt_mode = RETURNING;
    } else if (!close_target && sound == RADIO_NOISE && sound_serial != heard_serial && session_elapsed < radio_until &&
               distance(monster, radio_point) < sound_radius && clear_yard(monster, radio_point)) {
        heard_serial = sound_serial;
        investigation = radio_point;
        investigate_until = radio_until + 2.0;
        hunt_mode = INVESTIGATING;
        hunt_clock = 0;
        return;
    } else if (chasing_vehicle && occupied_vehicle && outdoors(vehicle) && gap < 88.0) {
        target = vehicle;
        if (gap > 9.0 && !vehicle_trail.empty()) {
            auto nearest = std::ranges::min_element(vehicle_trail, {}, [&](Point sample) { return distance(monster, sample); });
            if (distance(monster, *nearest) < 4.0 && nearest + 1 != vehicle_trail.end()) {
                ++nearest;
            }
            if (clear_yard(monster, *nearest)) {
                target = *nearest;
            }
        }
        if (!clear_yard(monster, target)) {
            hunt_mode = RETURNING;
            return;
        }
        const double forward_x = std::sin(heading);
        const double forward_z = std::cos(heading);
        const double offset_x = monster.x - vehicle.x;
        const double offset_z = monster.z - vehicle.z;
        const double along = std::abs(offset_x * forward_x + offset_z * forward_z);
        const double across = std::abs(offset_x * forward_z - offset_z * forward_x);
        const double half_length = vehicle_model == LAND_CRUISER ? 2.44 : 2.275;
        const double hull = vehicle_scale * std::min(half_length * gap / std::max(along, 0.001),
                                                     0.96 * gap / std::max(across, 0.001));
        const double body_gap = std::max(0.0, gap - hull);
        if (truck_follow_through > 0.0) {
            return;
        }
        if (truck_windup > 0.0) {
            if (body_gap > 1.85 || std::abs(speed) > 1.45 || vehicle.z < 14.0) {
                truck_windup = 0.0;
            } else {
                truck_windup += delta;
                if (truck_windup >= throw_windup_time) {
                    int seat = 4;
                    for (const auto &[id, occupant] : players) {
                        if (occupant.seat >= 0 && occupant.seat < seat) {
                            capture_player = id;
                            seat = occupant.seat;
                        }
                    }
                    capture_side = seat % 2 == 0 ? 1 : -1;
                    capture_scene = -1;
                    launch_vehicle();
                    hunt_mode = CAR_CAPTURE;
                    hunt_clock = 0.0;
                }
                return;
            }
        }
        if (body_gap <= 1.40 && hit_cooldown <= 0.0 && !truck_motion.active) {
            if (truck_still_time >= 0.20 && vehicle.z >= 14.0) {
                if (body_gap <= 1.16) {
                    truck_windup = std::max(delta, 0.001);
                    return;
                }
            } else {
                if (offset_x * forward_x + offset_z * forward_z < -1.35 && std::abs(speed) > 1.0) {
                    lift_rear_axle();
                } else {
                    speed *= 0.62;
                    hit_cooldown = 3.7;
                    ++truck_hits;
                }
                if (broken_light < 0) {
                    const double front_x = forward_z * offset_x - forward_x * offset_z;
                    broken_light = front_x > 0 ? 1 : 0;
                }
            }
        }
        if (body_gap <= 0.88) {
            return;
        }
    } else if (hunt_mode == CHASE_FOOT) {
        const auto *victim = outdoor_target(monster_sight, true);
        if (victim != nullptr) {
            target = victim->position;
            if (distance(monster, target) < 4.0) {
                pace = 3.1 + level * 0.18;
            }
        } else {
            hunt_mode = RETURNING;
        }
    } else {
        hunt_mode = RETURNING;
    }

    if (hunt_mode != RETURNING) {
        if (distance(monster, retreat_trail.back()) > 3.4) {
            retreat_trail.push_back(monster);
        }
        move_monster(target, pace * delta);
    }
}

void Whiteout::advance_car_capture(double delta) {
    const auto victim = players.find(capture_player);
    if (victim == players.end() || hunt_clock > 12.0) {
        capture_player = 0;
        capture_scene = -1;
        hunt_mode = RETURNING;
        return;
    }
    if (truck_motion.active) {
        return;
    }
    if (capture_scene < 0.0) {
        const Point door = vehicle_point(1.96 * capture_side, 0.39);
        const double lateral = (monster.x - vehicle.x) * std::cos(heading) - (monster.z - vehicle.z) * std::sin(heading);
        const double longitudinal = (monster.x - vehicle.x) * std::sin(heading) + (monster.z - vehicle.z) * std::cos(heading);
        Point approach = door;
        if (lateral * capture_side < 1.25) {
            const double end = std::copysign(3.22, longitudinal);
            const double side = std::abs(longitudinal) < 2.95 ? std::copysign(1.65, lateral) : capture_side * 1.65;
            approach = vehicle_point(side, end);
        }
        if (distance(monster, retreat_trail.back()) > 2.5) {
            retreat_trail.push_back(monster);
        }
        if (clear_yard(monster, approach)) {
            move_monster(approach, 6.5 * delta);
        }
        if (distance(monster, door) < 0.10) {
            capture_scene = 0.0;
        }
        return;
    }
    capture_scene += delta;
    if (capture_scene >= door_rip_at) {
        auto &door = torn_doors[capture_side > 0 ? 1 : 0];
        if (door.time < 0.0) {
            door = {vehicle, heading, session_elapsed};
        }
    }
    if (capture_scene >= capture_duration) {
        lose_life(victim->first, CAR_CAPTURE_LOSS);
        capture_scene = -1;
        capture_player = 0;
        hunt_mode = RETURNING;
        vehicle_pursuit_cooldown = 13.0;
    }
}

void Whiteout::advance_intrusion(double delta) {
    if (hunt_mode == WINDOW_ENTRY) {
        const double x = window_x[breach_window];
        const std::array route{
            PatrolStop{0, hunt_origin}, PatrolStop{4.4, {x, 12.8}}, PatrolStop{6.1, {x, 9.7}},
            PatrolStop{8.0, {x, 5.0}}, PatrolStop{10.4, {x + 1.1, 4.4}}, PatrolStop{12.0, {x, 5.0}},
            PatrolStop{14.0, {x, 12.8}}, PatrolStop{17.0, hunt_origin},
        };
        monster = follow_path(route, hunt_clock);
        if (hunt_clock >= route.back().first) {
            breach_window = -1;
            window_time = 38.0;
            hunt_cooldown = 4.0;
            hunt_mode = PATROL;
        }
        return;
    }
    const Point door = entering_garage ? garage_gate : side_door;
    const Point outside{door.x, 12.6};
    const Point inside{door.x, entering_garage ? 5.0 : 6.2};
    const Point search{entering_garage ? 14.5 : 8.2, entering_garage ? 0.0 : 5.7};
    const bool entrance_open = entering_garage ? (gate_broken || gate_time > 0.0) : room_doors.test(0);
    const double approach = std::clamp(distance(hunt_origin, outside) / 10.4, 0.7, 4.2);
    if (hunt_clock < approach + 0.55 && !entrance_open) {
        if (move_monster(hunt_origin, delta * 5.5)) {
            hunt_cooldown = 4.0;
            hunt_mode = PATROL;
        } else {
            hunt_clock -= delta;
        }
        return;
    }
    const std::array route{
        PatrolStop{0, hunt_origin}, PatrolStop{approach, outside}, PatrolStop{approach + 1.8, inside},
        PatrolStop{approach + 4.8, search}, PatrolStop{approach + 5.7, search}, PatrolStop{approach + 8.2, inside},
        PatrolStop{approach + 10.0, outside}, PatrolStop{2.0 * approach + 10.0, hunt_origin},
    };
    monster = follow_path(route, hunt_clock);
    if (hunt_clock >= route.back().first) {
        hunt_cooldown = gate_broken ? 4.8 : 12.0;
        hunt_mode = PATROL;
    }
}

void Whiteout::advance_gate_raid() {
    const std::array route{
        PatrolStop{0, hunt_origin}, PatrolStop{1.6, {18.4, 14.7}}, PatrolStop{2.15, {18.4, 11.1}},
        PatrolStop{gate_break_time, {18.4, 11.1}}, PatrolStop{4.65, {18.4, 5.4}}, PatrolStop{6.4, {15.7, 0}},
        PatrolStop{7.8, {10.9, 0}}, PatrolStop{10.6, {1.4, 0}}, PatrolStop{13.4, {4.9, 0}},
        PatrolStop{15.0, {10.9, 0}}, PatrolStop{16.4, {16.9, 0}}, PatrolStop{18.0, {18.4, 6.0}},
        PatrolStop{20.2, {18.4, 13.3}}, PatrolStop{23.0, hunt_origin},
    };
    monster = follow_path(route, hunt_clock);
    gate_scene = hunt_clock < 8.6 ? hunt_clock : -1.0;
    if (hunt_clock >= gate_break_time) {
        gate_broken = true;
        gate_time = 0.0;
    }
    if (hunt_clock >= route.back().first) {
        hunt_cooldown = 10.0;
        hunt_mode = PATROL;
    }
}

void Whiteout::start_assault() {
    const bool garage = (last_assault + 1) % 2 == 0 && !gate_broken;
    const Point entry = garage ? garage_gate : side_door;
    const Point approach{entry.x, entry.z + 1.76};
    assault_route.clear();
    if (!clear_yard(monster, approach)) {
        int nearest = -1;
        double distance_to_path = 1e9;
        const int count = static_cast<int>(patrol.size()) - 1;
        for (int index = 0; index < count; ++index) {
            const auto point = patrol[index].second;
            const double gap = distance(monster, point);
            if (gap < distance_to_path && clear_yard(monster, point)) {
                nearest = index;
                distance_to_path = gap;
            }
        }
        if (nearest < 0) {
            return;
        }
        for (int step = 0; step < count; ++step) {
            const Point point = patrol[(nearest + step) % count].second;
            assault_route.push_back(point);
            if (clear_yard(point, approach)) {
                break;
            }
        }
    }
    assault_route.push_back(approach);
    ++last_assault;
    hunt_mode = HOUSE_ASSAULT;
    breach_window = -1;
    assault_entry = garage ? 1 : 0;
    assault_clock = -1.0;
    assault_hits = 0;
    assault_sound = 1;
    assault_sound_at = monster;
    ++assault_sound_id;
}

void Whiteout::advance_assault(double delta) {
    const bool garage = assault_entry == 1;
    const Point entry = garage ? garage_gate : side_door;
    if (!assault_route.empty()) {
        if (move_monster(assault_route.front(), delta * (8.25 + 0.43 * std::min(aggression, 8)))) {
            assault_route.pop_front();
        }
        return;
    }
    assault_clock = std::max(assault_clock, 0.0) + delta;
    const int count = 3 + std::min(aggression - 1, 3);
    if (assault_hits < count && assault_clock >= assault_first_hit + assault_hits * assault_hit_spacing) {
        ++assault_hits;
        assault_sound = garage ? 3 : 2;
        assault_sound_at = entry;
        ++assault_sound_id;
        if (garage && gate_time <= 0.0 && !gate_broken) {
            gate_damage += 0.07 + 0.012 * std::min(aggression, 8);
            if (gate_damage >= 1.0) {
                gate_broken = true;
                gate_time = 0.0;
            }
        }
        if (!garage && assault_hits == count && aggression >= 3 && stage >= SEARCH) {
            room_doors.set(0);
        }
    }
    if (assault_clock < assault_first_hit + (count - 1) * assault_hit_spacing + 0.65) {
        return;
    }
    assault_entry = -1;
    assault_clock = -1.0;
    patrol_time = garage ? 0.0 : 84.5;
    if (stage >= SEARCH && (garage ? gate_broken || gate_time > 0.0 : room_doors.test(0))) {
        entering_garage = garage;
        hunt_origin = monster;
        hunt_clock = 0.0;
        hunt_mode = OPEN_ENTRY;
    } else {
        retreat_trail = {follow_path(patrol, patrol_time)};
        hunt_mode = RETURNING;
    }
}

void Whiteout::start_pounce() {
    if (stage < SEARCH || pounce_cooldown > 0.0 || hunt_mode == FOOT_POUNCE || hunt_mode == CAR_CAPTURE ||
        hunt_mode == GATE_RAID || hunt_mode == HOUSE_ASSAULT) {
        return;
    }
    const bool outside = outdoors(monster);
    if (!outside && hunt_mode != OPEN_ENTRY && hunt_mode != WINDOW_ENTRY && !gate_broken) {
        return;
    }
    int target = 0;
    double reach = proximity_range;
    const double monster_ground = outside ? forest::ground_height(monster) : 0.0;
    for (const auto &[id, player] : players) {
        const double gap = distance(player.position, monster);
        if (!player.visible_to_monster || player.lives <= 0 || player.closet >= 0 || player.seat >= 0 || player.aboard ||
            session_elapsed < player.safe_until || gap > reach || std::abs(player.altitude - monster_ground) > 1.32 ||
            outside != outdoors(player.position) ||
            (outside && !clear_yard(monster, player.position))) {
            continue;
        }
        const auto nearby = [&](const auto &entry) {
            const auto &[other_id, other] = entry;
            return other_id != id && other.lives > 0 && other.closet < 0 && other.seat < 0 && !other.aboard &&
                outdoors(other.position) == outside && std::abs(other.altitude - player.altitude) < 1.4 &&
                distance(other.position, player.position) < 3.8;
        };
        if (std::ranges::any_of(players, nearby)) {
            continue;
        }
        target = id;
        reach = gap;
    }
    if (target == 0) {
        return;
    }
    const Point target_position = players.at(target).position;
    const Point landing = between(target_position, monster, reach > 0.01 ? std::min(1.0, 1.76 / reach) : 0.0);
    if (hunt_mode == PATROL || retreat_trail.empty()) {
        retreat_trail = {monster};
    }
    pounce = {target, 0.0, monster, landing};
    breach_window = -1;
    hunt_mode = FOOT_POUNCE;
}

void Whiteout::advance_pounce(double delta) {
    pounce.time += delta;
    const double flight = std::clamp((pounce.time - 0.06) / (pounce_landing - 0.06), 0.0, 1.0);
    const double travel = flight * flight * (3.0 - 2.0 * flight);
    monster = between(pounce.origin, pounce.landing, travel);
    if (players.contains(pounce.victim) && pounce.time < pounce_duration) {
        return;
    }
    if (players.contains(pounce.victim)) {
        lose_life(pounce.victim, BIGFOOT_ATTACK);
    }
    pounce = {};
    pounce_cooldown = 4.5;
    hunt_mode = RETURNING;
}

void Whiteout::hunt(double delta) {
    const auto previous = monster;
    if (stage >= SEARCH && (shutters & all_shutters) != all_shutters) {
        window_time = std::max(0.0, window_time - delta);
    }
    if (vehicle.z < 11.5) {
        vehicle_trail.clear();
    } else if (vehicle_trail.empty() || distance(vehicle, vehicle_trail.back()) > 2.5) {
        vehicle_trail.push_back(vehicle);
        if (vehicle_trail.size() > 27) {
            vehicle_trail.pop_front();
        }
    }
    hit_cooldown = std::max(0.0, hit_cooldown - delta);
    pounce_cooldown = std::max(0.0, pounce_cooldown - delta);
    truck_follow_through = std::max(0.0, truck_follow_through - delta);
    vehicle_pursuit_cooldown = std::max(0.0, vehicle_pursuit_cooldown - delta);
    hunt_cooldown = std::max(0.0, hunt_cooldown - delta);
    hunt_clock += delta;
    aggression = static_cast<int>((session_elapsed + 0.00001) / aggression_interval);
    if (last_assault < aggression && !raid_pending && outdoors(monster) &&
        hunt_mode != HOUSE_ASSAULT && hunt_mode != GATE_RAID && hunt_mode != CAR_CAPTURE &&
        hunt_mode != WINDOW_ENTRY && hunt_mode != OPEN_ENTRY && hunt_mode != FOOT_POUNCE && !truck_motion.active) {
        start_assault();
    }
    start_pounce();
    const bool occupied_vehicle = std::ranges::any_of(players, [](const auto &entry) { return entry.second.seat >= 0; });
    bool close_target = false;
    if (hunt_mode != GATE_RAID && hunt_mode != CAR_CAPTURE && hunt_mode != HOUSE_ASSAULT && hunt_mode != FOOT_POUNCE && outdoors(monster)) {
        const auto *walker = outdoor_target(monster_sight, true);
        const double car_gap = distance(monster, vehicle);
        const bool near_vehicle = occupied_vehicle && vehicle_pursuit_cooldown <= 0.0 &&
            car_gap <= proximity_range && clear_yard(monster, vehicle);
        if (walker != nullptr || near_vehicle) {
            const auto chase = near_vehicle && (walker == nullptr || car_gap < distance(monster, walker->position))
                ? CHASE_CAR : CHASE_FOOT;
            if (hunt_mode != chase) {
                if (hunt_mode == PATROL) {
                    retreat_trail = {monster};
                }
                breach_window = -1;
                hunt_mode = chase;
                hunt_clock = 0;
            }
            close_target = true;
        }
    }
    switch (hunt_mode) {
    case PATROL:
        patrol_house(delta);
        break;
    case CHASE_CAR:
    case CHASE_FOOT:
        pursue(delta, close_target, occupied_vehicle);
        break;
    case RETURNING:
        if (move_monster(retreat_trail.back(), (raid_pending ? 12.0 : 8.0) * delta)) {
            retreat_trail.pop_back();
            if (retreat_trail.empty()) {
                hunt_cooldown = 8.0;
                hunt_mode = PATROL;
            }
        }
        break;
    case WINDOW_ENTRY:
    case OPEN_ENTRY:
        advance_intrusion(delta);
        break;
    case GATE_RAID:
        advance_gate_raid();
        break;
    case INVESTIGATING:
        investigate(delta);
        break;
    case ROADSIDE:
        watch_road(delta);
        break;
    case CAR_CAPTURE:
        advance_car_capture(delta);
        break;
    case HOUSE_ASSAULT:
        advance_assault(delta);
        break;
    case FOOT_POUNCE:
        advance_pounce(delta);
        break;
    }
    if (hunt_mode != CHASE_CAR) {
        truck_windup = 0.0;
    }
    monster_speed = delta > 0.0 ? distance(previous, monster) / delta : 0.0;
    if (delta > 0.0) {
        const bool charging_gate = hunt_mode == GATE_RAID && hunt_clock < 2.12 && monster_speed > 0.15;
        const double sprint_threshold = monster_running ? 3.85 : 4.75;
        monster_running = charging_gate || monster_speed >= sprint_threshold;
    }
    const bool intruder = hunt_mode == WINDOW_ENTRY || hunt_mode == OPEN_ENTRY || hunt_mode == GATE_RAID;
    const bool monster_outside = outdoors(monster);
    threat = intruder && !monster_outside ? 2 : 0;
    if (hunt_mode == FOOT_POUNCE || pounce_cooldown > 4.4) {
        return;
    }
    for (auto &[id, player] : players) {
        if (player.lives == 0 || session_elapsed < player.safe_until ||
            player.closet >= 0 || player.seat >= 0 || player.aboard || distance(player.position, monster) >= 1.48 ||
            (player.sight_checked && !player.visible_to_monster)) {
            continue;
        }
        const bool outside = outdoors(player.position);
        if ((outside && monster_outside && clear_yard(monster, player.position)) ||
            (!outside && threat == 2 && player.altitude < 2.8)) {
            lose_life(id, BIGFOOT_ATTACK);
        }
    }
}

std::string Whiteout::snapshot() const {
    std::ostringstream out;
    out.imbue(std::locale::classic());
    out << std::fixed << std::setprecision(4);
    const Point angles = aim();
    const double runway_time = std::min(flight_time, flight_liftoff);
    const double airborne_time = std::max(flight_time - flight_liftoff, 0.0);
    const double climb_time = std::min(airborne_time, 2.6);
    const double climb = std::max(0.0, 1.65 * climb_time * climb_time +
        std::max(airborne_time - climb_time, 0.0) * 8.58 - altitude_loss);
    const double airspeed = ground_acceleration * runway_time + std::min(airborne_time * 1.45, 12.0);
    const double acceleration_time = std::min(airborne_time, 12.0 / 1.45);
    const double travel = 0.5 * ground_acceleration * runway_time * runway_time +
        ground_acceleration * runway_time * airborne_time + 0.725 * acceleration_time * acceleration_time +
        std::max(airborne_time - acceleration_time, 0.0) * 12.0;
    const bool engine_out = recovery_time >= 0 && engine_restart < engine_hold_time;
    const double nose_pitch = engine_out ? -0.09 : std::clamp((flight_time - 4.55) * 0.12, 0.0, 0.17);
    const double lift = truck_motion.active ? std::max(0.0, truck_motion.altitude - forest::ground_height(vehicle)) : 0.0;
    double throw_pose = -1.0;
    if (truck_windup > 0.0) {
        throw_pose = truck_windup / throw_windup_time;
    } else if (truck_follow_through > 0.0) {
        throw_pose = 2.0 - truck_follow_through / throw_follow_through_time;
    }
    out << "{\"stage\":" << stage << ",\"difficulty\":" << difficulty
        << ",\"peaceful\":" << (difficulty == EXPLORATION ? "true" : "false")
        << ",\"flight_attack\":" << (flight_attack_active() ? "true" : "false")
        << ",\"elapsed\":" << session_elapsed
        << ",\"levers\":" << levers << ",\"lock_open\":" << (lock_open ? 1 : 0)
        << ",\"collected\":" << collected << ",\"tires\":" << tires << ",\"fueled\":" << (fueled ? 1 : 0)
        << ",\"vehicle_model\":" << vehicle_model
        << ",\"headlights\":" << (headlights ? "true" : "false")
        << ",\"brake_lights\":" << (brake_lights ? "true" : "false")
        << ",\"broken_light\":" << broken_light << ",\"light_progress\":" << headlight_repair.progress / light_repair_time
        << ",\"service_bay\":" << (at_service_bay() ? "true" : "false")
        << ",\"car\":[" << vehicle.x << ',' << vehicle.z << ',' << heading << ',' << steering << ']'
        << ",\"suspension\":[" << chassis_pitch << ',' << chassis_roll;
    for (const double movement : wheel_travel) {
        out << ',' << movement;
    }
    out << ']'
        << ",\"on_road\":" << (on_road ? "true" : "false") << ",\"speed\":" << speed << ",\"cargo\":" << trunk.size()
        << ",\"map_owner\":" << map_owner << ",\"map_reader\":" << map_reader()
        << ",\"room_doors\":[" << (room_doors.to_ullong() & 0xffffffffULL) << ',' << (room_doors.to_ullong() >> 32) << ']'
        << ",\"barricades\":[" << (barricades.to_ullong() & 0xffffffffULL) << ',' << (barricades.to_ullong() >> 32) << ']'
        << ",\"crowbar\":[" << crowbar_owner << ',' << crowbar_position.x << ',' << crowbar_height << ',' << crowbar_position.z << ']'
        << ",\"prying\":[" << prying.door << ',' << (prying.door < 0 ? 0.0 : 1.0 - prying.remaining / pry_duration) << ']'
        << ",\"broken_barricade\":[" << broken_barricade << ',' << broken_barricade_side << ']'
        << ",\"storage\":" << storage.to_ulong()
        << ",\"note\":" << (note_found ? terminal_pin : 0)
        << ",\"terminal\":" << (terminal_ready ? "true" : "false")
        << ",\"powered\":" << (powered ? "true" : "false") << ",\"power_time\":" << power_time
        << ",\"breaker_step\":" << breaker_step << ",\"breaker_progress\":" << breaker_repair.progress / (breaker_step == 0 ? 2.0 : 2.6)
        << ",\"shutters\":" << shutters << ",\"window_time\":" << window_time
        << ",\"breach\":" << breach_window << ",\"gate_time\":" << gate_time
        << ",\"gate_broken\":" << (gate_broken ? "true" : "false") << ",\"gate_scene\":" << gate_scene
        << ",\"truck_hits\":" << truck_hits << ",\"monster_speed\":" << monster_speed
        << ",\"assault\":[" << aggression << ',' << assault_entry << ',' << assault_clock << ',' << assault_sound_id
        << ',' << assault_sound << ',' << assault_sound_at.x << ',' << assault_sound_at.z << ']'
        << ",\"pounce\":[" << pounce.victim << ',' << pounce.time << ',' << pounce.landing.x << ',' << pounce.landing.z << ']'
        << ",\"truck_motion\":{\"active\":" << (truck_motion.active ? "true" : "false")
        << ",\"airborne\":" << (truck_motion.airborne ? "true" : "false")
        << ",\"lift\":" << lift << ",\"pitch\":" << truck_motion.pitch << ",\"roll\":" << truck_motion.roll
        << ",\"attack\":" << throw_pose << ",\"throws\":" << truck_throws << ",\"landings\":" << truck_landings
        << ",\"rear_pitch\":" << rear_pitch << ",\"rear_strikes\":" << rear_strikes << '}'
        << ",\"car_attack\":[" << capture_player << ',' << capture_side << ',' << capture_scene << ']'
        << ",\"torn_doors\":[";
    for (std::size_t index = 0; index < torn_doors.size(); ++index) {
        const auto &door = torn_doors[index];
        out << (index ? "," : "") << '[' << (door.time < 0.0 ? -1.0 : std::min(session_elapsed - door.time, 2.5))
            << ',' << door.position.x << ',' << door.position.z << ',' << door.heading << ']';
    }
    out << ']'
        << ",\"trip\":" << trip << ",\"road_beat\":" << road_beat()
        << ",\"sound\":[" << sound_serial << ',' << sound << ',' << sound_point.x << ',' << sound_point.z << ']'
        << ",\"radio\":[" << std::max(0.0, radio_until - session_elapsed) << ',' << radio_point.x << ',' << radio_point.z << ',' << radio_height << ']'
        << ",\"monster_run\":" << (monster_running ? "true" : "false")
        << ",\"threat\":" << threat << ",\"monster\":[" << monster.x << ',' << monster.z
        << "],\"flight\":" << flight_time << ",\"aim\":[" << angles.x << ',' << angles.z
        << "],\"recovery\":[" << recovery_time << ',' << flight_course << ',' << stable_time / course_hold_time
        << ',' << engine_restart / engine_hold_time << ',' << pilot_id
        << "],\"aircraft\":[" << travel << ',' << climb << ',' << nose_pitch << ',' << airspeed
        << "],\"ending\":" << ending << ",\"alive\":" << living_count() << ",\"supplies\":[";
    for (std::size_t index = 0; index < supplies.size(); ++index) {
        out << (index ? "," : "") << supplies[index];
    }
    out << "],\"parts\":[";
    for (std::size_t index = 0; index < parts.size(); ++index) {
        out << (index ? "," : "") << '[' << sources[index] << ',' << parts[index];
        if (parts[index] == ON_GROUND) {
            out << ',' << dropped_at[index].x << ',' << dropped_height[index] << ',' << dropped_at[index].z;
        }
        out << ']';
    }
    out << "],\"players\":{";
    bool first = true;
    for (const auto &[id, player] : players) {
        out << (first ? "" : ",") << '"' << id << "\":[" << player.role << ',' << player.carry << ','
            << player.seat << ',' << player.closet << ',' << (player.aboard ? 1 : 0) << ',' << player.caught
            << ',' << player.lives << ',' << player.temperature << ',' << player.life_loss << ']';
        first = false;
    }
    out << "},\"rescue\":{\"kits\":[" << medkits[0] << ',' << medkits[1] << ',' << medkits[2] << "],\"bodies\":{";
    first = true;
    for (const auto &[id, body] : bodies) {
        out << (first ? "" : ",") << '"' << id << "\":[" << body.carrier << ',' << body.position.x
            << ',' << body.height << ',' << body.position.z << ']';
        first = false;
    }
    out << "},\"revivals\":{";
    first = true;
    for (const auto &[id, revived] : revivals) {
        const auto &at = revived.location;
        out << (first ? "" : ",") << '"' << id << "\":[" << revived.serial << ',' << at.position.x
            << ',' << at.height << ',' << at.position.z << ']';
        first = false;
    }
    out << "}}}";
    return out.str();
}

std::string Whiteout::layout() {
    std::ostringstream out;
    out.imbue(std::locale::classic());
    out << std::fixed << std::setprecision(3);
    out << "{\"vehicle_scale\":" << vehicle_scale << ",\"monster_sight\":" << monster_sight << ",\"points\":[";
    for (std::size_t index = 0; index < forest::nodes.size(); ++index) {
        const auto node = forest::nodes[index];
        out << (index ? "," : "") << '[' << node.x << ',' << node.z << ',' << forest::elevation[index] << ']';
    }
    out << "],\"route_size\":" << forest::route_size << ",\"branches\":[";
    bool first = true;
    for (auto [start, end] : forest::branches) {
        out << (first ? "" : ",") << '[' << start << ',' << end << ']';
        first = false;
    }
    out << "],\"service_bays\":[";
    first = true;
    for (const Point bay : forest::service_bays) {
        out << (first ? "" : ",") << '[' << bay.x << ',' << bay.z << ']';
        first = false;
    }
    out << "],\"medkits\":[";
    first = true;
    for (const auto &spot : medkit_spots) {
        out << (first ? "" : ",") << '[' << spot.position.x << ',' << spot.height << ',' << spot.position.z << ']';
        first = false;
    }
    out << "],\"warming_hut\":[" << forest::warming_hut_min.x << ',' << forest::warming_hut_min.z << ','
        << forest::warming_hut_max.x << ',' << forest::warming_hut_max.z << ']'
        << ",\"airfield_elevation\":" << forest::airfield_elevation
        << ",\"terrain_origin\":[" << forest::terrain_origin.x << ',' << forest::terrain_origin.z << ']'
        << ",\"terrain_step\":" << forest::terrain_step
        << ",\"terrain_size\":[" << forest::terrain_width << ',' << forest::terrain_depth << ']'
        << ",\"terrain\":[";
    first = true;
    for (const auto sample : forest::terrain()) {
        out << (first ? "" : ",") << sample.height << ',' << std::min(sample.road_distance, 12.0);
        first = false;
    }
    out << "]}";
    return out.str();
}

std::string Whiteout::exchange(const std::string &command) {
    std::istringstream input(command);
    input.imbue(std::locale::classic());
    std::string verb;
    input >> verb;
    if (verb == "state") {
        return snapshot();
    }
    if (verb == "layout") {
        return layout();
    }
    if (verb == "reset") {
        int level = 1;
        unsigned seed = 0;
        if (input >> level >> seed) {
            reset(level, seed);
        }
    } else if (verb == "add") {
        int id = 0;
        if (input >> id && stage == LOBBY && id > 0 && players.size() < 7 && players.try_emplace(id).second) {
            join_order.push_back(id);
        }
    } else if (verb == "remove") {
        int id = 0;
        if (input >> id) {
            remove(id);
        }
    } else if (verb == "start") {
        unsigned long long boardable_doors = 0;
        int camera_door = -1;
        int cabin_doors = 0;
        input >> boardable_doors >> camera_door >> cabin_doors;
        start(boardable_doors, camera_door, cabin_doors);
    } else if (verb == "use") {
        int id = 0;
        int target = 0;
        int detail = 0;
        double yaw = 0;
        double pitch = 0;
        if (input >> id >> target >> detail >> yaw >> pitch) {
            return std::to_string(use(id, target, detail, yaw, pitch));
        }
    } else if (verb == "controls") {
        int id = 0;
        double steer = 0.0;
        int holding = 0;
        if (input >> id >> steer >> holding && std::isfinite(steer)) {
            const auto player = players.find(id);
            if (player != players.end() && player->second.lives > 0) {
                player->second.steering_input = std::clamp(steer, -1.0, 1.0);
                player->second.holding_use = holding != 0;
                double height = 0.0;
                if (input >> height && std::isfinite(height)) {
                    player->second.altitude = std::clamp(height, -4.0, 110.0);
                }
                int visible = 0;
                player->second.sight_checked = static_cast<bool>(input >> visible);
                player->second.visible_to_monster = visible != 0;
            }
        }
    } else if (verb == "tick") {
        double elapsed = 0;
        int throttle = 0;
        double turn = 0;
        int brake = 0;
        if (input >> elapsed >> throttle >> turn >> brake && std::isfinite(elapsed) && std::isfinite(turn)) {
            int id = 0;
            Point position;
            while (input >> id >> position.x >> position.z) {
                auto found = players.find(id);
                if (found != players.end() && found->second.lives > 0 && std::isfinite(position.x) && std::isfinite(position.z)) {
                    found->second.position = position;
                }
            }
            tick(std::clamp(elapsed, 0.0, 0.25), throttle, std::clamp(turn, -1.0, 1.0), brake != 0);
        }
    }
    return {};
}


