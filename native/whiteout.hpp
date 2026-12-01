#pragma once

#include "forest.hpp"

#include <array>
#include <bitset>
#include <deque>
#include <map>
#include <random>
#include <string>
#include <vector>

class Whiteout {
public:
    std::string exchange(const std::string &command);

private:
    enum Stage { LOBBY, LOCKED, SEARCH, GARAGE, TRANSFER, BOARDING, FLIGHT, WON, LOST };
    enum Difficulty { CALM, BLIZZARD, STORM, EXPLORATION };
    enum Ending { NO_ENDING, SHOT_MISSED, CRASH_AFTER_HIT, ESCAPED_AFTER_HIT, CRASH_WITHOUT_SHOT, SAFE_FLIGHT, OUT_OF_LIVES };
    enum LifeLoss { NO_LIFE_LOSS, BIGFOOT_ATTACK, CAR_CAPTURE_LOSS, FREEZING };
    enum PartState { AT_SOURCE, CARRIED, IN_TRUNK, UNLOADED, INSTALLED, ON_GROUND };
    enum VehicleModel { RANGER_RAPTOR, LAND_CRUISER };
    enum HuntMode { PATROL, CHASE_CAR, CHASE_FOOT, RETURNING, WINDOW_ENTRY, OPEN_ENTRY, GATE_RAID, INVESTIGATING, ROADSIDE, CAR_CAPTURE, HOUSE_ASSAULT, FOOT_POUNCE };
    enum Noise { QUIET, DOOR_NOISE, ENGINE_NOISE, DROP_NOISE, RADIO_NOISE, PRY_NOISE };
    enum RoadBeat { EASY_RUN, ROADSIDE_GLIMPSE, ENGINE_CHASE, QUIET_RUN, WAITING_IN_FOG };
    enum Target {
        STARTER_KEY = 4, GARAGE_KEY, FIRST_TIRE, FUEL = 10, GARAGE_DOOR,
        REPAIR_CAR, TRUNK, SEAT, PLANE, WARDROBE, SHOT, LEAVE, DROP, FIRST_PART,
        HEADLIGHTS = FIRST_PART + 12, ROUTE_MAP, ROOM_DOOR, STORAGE,
        PASSWORD_NOTE, TERMINAL, TERMINAL_PIN, SHUTTER, OUTER_GATE, BREAKER, DECOY, REPAIR_HEADLIGHT,
        TAKE_CROWBAR, DROP_CROWBAR, TAKE_MEDKIT, CARRY_BODY, DROP_BODY, REVIVE_BODY
    };
    enum Feedback {
        OK, UNAVAILABLE, LEVER_CHANGED, LOCK_OPEN, GOT_KEY, GOT_TIRE,
        GOT_FUEL, MISSING_SUPPLIES, GARAGE_OPEN, CAR_PART, CAR_READY,
        HANDS_FULL, TRUNK_FULL, NEED_TWO_SEATS, LOADED, UNLOADED_PART,
        EMPTY_TRUNK, PARK_FIRST, SEATS_FULL, DRIVER, PASSENGER, OUT,
        DELIVER_VIA_CAR, INSTALLED_PART, PLANE_READY, BOARDED, HIDING,
        CLOSET_FULL, DROPPED, MISSED, HIT, ESCAPED, HEADLIGHTS_ON, HEADLIGHTS_OFF,
        GOT_MAP, NEED_MAP, DOOR_MOVED, STORAGE_MOVED, NOTE_FOUND,
        TERMINAL_LOCKED, TERMINAL_READY, BAD_PIN, STORAGE_CLOSED, SHUTTER_SECURED,
        GATE_OPENED, GATE_CLOSED, GATE_DANGER, GATE_BLOCKED, POWER_OUT, POWER_RESTORED,
        SHUTTER_OPENED, GATE_DESTROYED, HOLD_REPAIR, RADIO_PLACED, RADIO_CHARGING, PARK_AT_LIGHT, FINAL_PART_LOCKED,
        CROWBAR_TAKEN, CROWBAR_DROPPED, NEED_CROWBAR, MEDKIT_TAKEN, BODY_LIFTED, BODY_SET_DOWN, REVIVED, NEED_MEDKIT
    };
    using Point = forest::Point;
    struct Player {
        int role = 0;
        int carry = -1;
        int seat = -1;
        int closet = -1;
        int caught = 0;
        bool aboard = false;
        Point position;
        double altitude = 0;
        int lives = 3;
        double temperature = 37.0;
        double safe_until = 0;
        LifeLoss life_loss = NO_LIFE_LOSS;
        double steering_input = 0;
        bool holding_use = false;
        bool visible_to_monster = false;
        bool sight_checked = false;
    };
    struct Repair {
        int actor = 0;
        double progress = 0;
        double grace = 0;
    };
    struct Prying {
        int door = -1;
        int side = 1;
        double remaining = 0;
        double start_grace = 0;
        Point origin;
        double height = 0;
    };
    struct Body {
        Point position;
        double height = 0.0;
        int carrier = 0;
    };
    struct Revival {
        Body location;
        int serial = 0;
    };
    struct Pounce {
        int victim = 0;
        double time = -1.0;
        Point origin;
        Point landing;
    };
    struct TruckMotion {
        bool active = false;
        bool airborne = false;
        bool bounced = false;
        Point velocity;
        double altitude = 0;
        double vertical_speed = 0;
        double pitch = 0;
        double roll = 0;
        double pitch_rate = 0;
        double roll_rate = 0;
        double yaw_rate = 0;
    };
    struct TornDoor {
        Point position;
        double heading = 0;
        double time = -1;
    };

    Stage stage = LOBBY;
    Difficulty difficulty = BLIZZARD;
    std::mt19937 random{std::random_device{}()};
    std::map<int, Player> players;
    std::vector<int> join_order;
    std::array<int, 6> supplies{};
    std::array<int, 12> sources{};
    std::array<PartState, 12> parts{};
    std::array<Point, 12> dropped_at{};
    std::array<double, 12> dropped_height{};
    std::bitset<12> dropped_after_delivery;
    std::vector<int> trunk;
    int levers = 0;
    int combination = 1;
    bool lock_open = false;
    unsigned collected = 0;
    int tires = 0;
    bool fueled = false;
    VehicleModel vehicle_model = RANGER_RAPTOR;
    bool headlights = false;
    bool brake_lights = false;
    int broken_light = -1;
    Repair headlight_repair;
    Point vehicle = forest::garage;
    double heading = 0;
    double steering = 0;
    double throttle_response = 0;
    double speed = 0;
    std::array<double, 4> wheel_travel{-0.041, -0.046, -0.041, -0.046};
    std::array<double, 4> wheel_velocity{};
    double chassis_pitch = 0;
    double chassis_roll = 0;
    bool on_road = true;
    int map_owner = 0;
    std::bitset<64> room_doors;
    std::bitset<64> barricades;
    int crowbar_owner = 0;
    Point crowbar_position{-7.24, -5.92};
    double crowbar_height = 0.048;
    Prying prying;
    int broken_barricade = -1;
    int broken_barricade_side = 1;
    std::array<int, 3> medkits{};
    std::map<int, Body> bodies;
    std::map<int, Revival> revivals;
    std::bitset<20> storage;
    int terminal_pin = 0;
    bool note_found = false;
    bool terminal_ready = false;
    int threat = 0;
    unsigned shutters = 0;
    double session_elapsed = 0;
    double window_time = 300;
    double power_time = 600;
    bool powered = true;
    int breaker_step = 0;
    Repair breaker_repair;
    double gate_time = 0;
    bool gate_broken = false;
    bool raid_pending = false;
    double gate_scene = -1.0;
    double patrol_time = 29;
    Point monster{20, -43};
    HuntMode hunt_mode = PATROL;
    double hunt_clock = 0;
    double hunt_cooldown = 0;
    double monster_speed = 0;
    bool monster_running = false;
    Point hunt_origin;
    int breach_window = -1;
    bool entering_garage = false;
    int aggression = 0;
    int last_assault = 0;
    int assault_entry = -1;
    double assault_clock = -1.0;
    int assault_hits = 0;
    int assault_sound_id = 0;
    int assault_sound = 0;
    Point assault_sound_at;
    double gate_damage = 0.0;
    Pounce pounce;
    double pounce_cooldown = 0.0;
    std::deque<Point> assault_route;
    std::deque<Point> vehicle_trail;
    std::vector<Point> retreat_trail;
    double hit_cooldown = 0;
    double vehicle_pursuit_cooldown = 0;
    int truck_hits = 0;
    TruckMotion truck_motion;
    double truck_windup = 0;
    double truck_follow_through = 0;
    double rear_pitch = 0;
    double rear_pitch_rate = 0;
    double truck_still_time = 0;
    int rear_strikes = 0;
    int truck_throws = 0;
    int truck_landings = 0;
    int capture_player = 0;
    int capture_side = 1;
    double capture_scene = -1;
    std::array<TornDoor, 2> torn_doors;
    std::array<RoadBeat, 4> road_beats{ROADSIDE_GLIMPSE, ENGINE_CHASE, QUIET_RUN, WAITING_IN_FOG};
    int trip = 0;
    bool road_encounter = false;
    Point roadside_point;
    Noise sound = QUIET;
    int sound_serial = 0;
    int heard_serial = 0;
    Point sound_point;
    double sound_radius = 0;
    double heard_until = 0;
    double radio_until = 0;
    double radio_pulse = 0;
    Point radio_point;
    double radio_height = 0.0;
    Point investigation;
    double investigate_until = 0;
    double flight_time = 0;
    double phase = 0;
    int pilot_id = 0;
    double recovery_time = -1;
    double flight_course = 0;
    double altitude_loss = 0;
    double stable_time = 0;
    double engine_restart = 0;
    Ending ending = NO_ENDING;

    void reset(int level, unsigned seed);
    void start(unsigned long long boardable_doors, int camera_door, int cabin_doors);
    void remove(int id);
    Feedback use(int id, int target, int detail, double yaw, double pitch);
    Feedback use_car(Player &player, int target);
    Feedback use_plane(Player &player);
    void check_boarding();
    int living_count() const;
    void check_survivors();
    void lose_life(int id, LifeLoss cause);
    int carried_body(int id) const;
    void release_rescue_items(int id, const Player &player, bool return_kits);
    Feedback use_rescue(int id, Player &player, int target, int detail);
    void update_survival(double delta);
    void drop_part(Player &player, double height);
    void return_part(Player &player);
    void tick(double delta, int throttle, double turn, bool brake);
    void drive(double delta, int throttle, double turn, bool brake);
    bool can_move_vehicle(Point next) const;
    void launch_vehicle();
    void lift_rear_axle();
    void advance_truck_throw(double delta);
    void advance_car_capture(double delta);
    Point vehicle_point(double across, double along) const;
    void update_suspension(double delta, double acceleration, double cornering);
    int navigator(int excluding = 0) const;
    int map_reader() const;
    void share_map_in_car();
    double gate_safe_time() const;
    bool gate_blocked() const;
    Feedback use_gate(const Player &player, int detail);
    void update_house(double delta);
    void update_repairs(double delta);
    void update_prying(double delta);
    void return_crowbar(int id);
    Feedback begin_repair(Repair &repair, int id);
    bool at_service_bay() const;
    void make_noise(Noise kind, Point at, double radius);
    RoadBeat road_beat() const;
    void investigate(double delta);
    void watch_road(double delta);
    void fly(double delta);
    void hunt(double delta);
    void patrol_house(double delta);
    void pursue(double delta, bool close_target, bool occupied_vehicle);
    void advance_intrusion(double delta);
    void advance_gate_raid();
    void start_assault();
    void advance_assault(double delta);
    void start_pounce();
    void advance_pounce(double delta);
    bool move_monster(Point target, double step);
    Player *outdoor_target(double reach, bool require_sight = false);
    bool flight_attack_active() const;
    Point aim() const;
    std::string snapshot() const;
    static std::string layout();
};
