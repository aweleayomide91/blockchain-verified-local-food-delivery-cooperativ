;; Route Optimizer Smart Contract
;; Manages delivery route optimization and driver assignment for the food delivery cooperative

;; Constants
(define-constant ERR_NOT_AUTHORIZED (err u200))
(define-constant ERR_INVALID_LOCATION (err u201))
(define-constant ERR_DRIVER_NOT_FOUND (err u202))
(define-constant ERR_DELIVERY_NOT_FOUND (err u203))
(define-constant ERR_DELIVERY_ALREADY_ASSIGNED (err u204))
(define-constant ERR_DELIVERY_ALREADY_COMPLETED (err u205))
(define-constant ERR_INVALID_DELIVERY_STATUS (err u206))
(define-constant ERR_DRIVER_NOT_AVAILABLE (err u207))
(define-constant ERR_INSUFFICIENT_RATING (err u208))
(define-constant ERR_MAX_DELIVERIES_REACHED (err u209))

(define-constant CONTRACT_OWNER tx-sender)
(define-constant MAX_COORDINATE_VALUE 10000)
(define-constant MIN_COORDINATE_VALUE -10000)
(define-constant MAX_ACTIVE_DELIVERIES u5)
(define-constant MINIMUM_DRIVER_RATING u300)
(define-constant DELIVERY_FEE_BASE u100)
(define-constant DISTANCE_FEE_MULTIPLIER u10)

;; Data Variables
(define-data-var next-delivery-id uint u1)
(define-data-var total-drivers uint u0)
(define-data-var total-deliveries uint u0)
(define-data-var total-completed-deliveries uint u0)
(define-data-var total-fees-collected uint u0)

;; Data Maps
(define-map Drivers
  principal
  {
    location: { x: int, y: int },
    is-available: bool,
    current-deliveries: uint,
    total-deliveries-completed: uint,
    rating: uint,
    earnings: uint,
    joined-at: uint,
    vehicle-type: (string-ascii 20)
  }
)

(define-map Deliveries
  uint
  {
    restaurant: principal,
    customer: principal,
    driver: (optional principal),
    pickup-location: { x: int, y: int },
    delivery-location: { x: int, y: int },
    status: (string-ascii 20),
    created-at: uint,
    assigned-at: (optional uint),
    completed-at: (optional uint),
    estimated-distance: uint,
    delivery-fee: uint,
    priority: uint
  }
)

(define-map DeliveryRatings
  uint
  {
    customer-rating: uint,
    driver-rating: uint,
    restaurant-rating: uint,
    delivery-time: uint,
    rated-at: uint
  }
)

(define-map RouteOptimization
  principal
  {
    current-route: (list 5 uint),
    route-distance: uint,
    estimated-completion: uint,
    route-efficiency: uint
  }
)

;; Private Functions

;; Calculate Manhattan distance between two points
(define-private (calculate-distance (point1 { x: int, y: int }) (point2 { x: int, y: int }))
  (to-uint (+ (if (>= (get x point1) (get x point2))
                (- (get x point1) (get x point2))
                (- (get x point2) (get x point1))
              )
              (if (>= (get y point1) (get y point2))
                (- (get y point1) (get y point2))
                (- (get y point2) (get y point1))
              )
           )
  )
)

;; Validate coordinate values
(define-private (is-valid-location (location { x: int, y: int }))
  (and
    (<= (get x location) MAX_COORDINATE_VALUE)
    (>= (get x location) MIN_COORDINATE_VALUE)
    (<= (get y location) MAX_COORDINATE_VALUE)
    (>= (get y location) MIN_COORDINATE_VALUE)
  )
)

;; Calculate delivery fee based on distance
(define-private (calculate-delivery-fee (distance uint) (priority uint))
  (let (
    (base-fee DELIVERY_FEE_BASE)
    (distance-fee (* distance DISTANCE_FEE_MULTIPLIER))
    (priority-multiplier (+ u100 (* priority u20)))
  )
    (/ (* (+ base-fee distance-fee) priority-multiplier) u100)
  )
)

;; Find closest available driver
(define-private (find-closest-driver (pickup-location { x: int, y: int }) (required-rating uint))
  ;; This is a simplified implementation - in practice, you'd iterate through all drivers
  (some tx-sender) ;; Placeholder - returns the transaction sender as closest driver
)

;; Update driver rating based on delivery performance
(define-private (update-driver-rating (driver principal) (performance-rating uint))
  (match (map-get? Drivers driver)
    driver-data
    (let (
      (current-rating (get rating driver-data))
      (completed-deliveries (get total-deliveries-completed driver-data))
      (new-rating (if (> completed-deliveries u0)
                    (/ (+ (* current-rating completed-deliveries) performance-rating) (+ completed-deliveries u1))
                    performance-rating
                  ))
    )
      (map-set Drivers driver
        (merge driver-data { rating: new-rating })
      )
      true
    )
    false
  )
)

;; Calculate route efficiency score
(define-private (calculate-route-efficiency (driver principal) (deliveries (list 5 uint)))
  (let (
    (driver-data (unwrap! (map-get? Drivers driver) u0))
    (driver-location (get location driver-data))
  )
    ;; Simplified efficiency calculation
    (/ u1000 (+ (len deliveries) u1))
  )
)

;; Public Functions

;; Register a new driver
(define-public (register-driver (location { x: int, y: int }) (vehicle-type (string-ascii 20)))
  (begin
    (asserts! (is-valid-location location) ERR_INVALID_LOCATION)
    (asserts! (is-none (map-get? Drivers tx-sender)) ERR_DRIVER_NOT_AVAILABLE)
    
    (map-set Drivers tx-sender
      {
        location: location,
        is-available: true,
        current-deliveries: u0,
        total-deliveries-completed: u0,
        rating: u500, ;; Starting rating out of 1000
        earnings: u0,
        joined-at: block-height,
        vehicle-type: vehicle-type
      }
    )
    
    (var-set total-drivers (+ (var-get total-drivers) u1))
    (ok true)
  )
)

;; Update driver location
(define-public (update-driver-location (new-location { x: int, y: int }))
  (let (
    (driver-data (unwrap! (map-get? Drivers tx-sender) ERR_DRIVER_NOT_FOUND))
  )
    (asserts! (is-valid-location new-location) ERR_INVALID_LOCATION)
    
    (map-set Drivers tx-sender
      (merge driver-data { location: new-location })
    )
    
    (ok true)
  )
)

;; Set driver availability
(define-public (set-driver-availability (available bool))
  (let (
    (driver-data (unwrap! (map-get? Drivers tx-sender) ERR_DRIVER_NOT_FOUND))
  )
    (map-set Drivers tx-sender
      (merge driver-data { is-available: available })
    )
    
    (ok true)
  )
)

;; Request a new delivery
(define-public (request-delivery 
    (restaurant principal) 
    (customer principal) 
    (pickup-location { x: int, y: int }) 
    (delivery-location { x: int, y: int })
    (priority uint)
  )
  (begin
    (asserts! (is-valid-location pickup-location) ERR_INVALID_LOCATION)
    (asserts! (is-valid-location delivery-location) ERR_INVALID_LOCATION)
    (asserts! (<= priority u5) ERR_INVALID_DELIVERY_STATUS)
    
    (let (
      (delivery-id (var-get next-delivery-id))
      (distance (calculate-distance pickup-location delivery-location))
      (delivery-fee (calculate-delivery-fee distance priority))
    )
      (map-set Deliveries delivery-id
        {
          restaurant: restaurant,
          customer: customer,
          driver: none,
          pickup-location: pickup-location,
          delivery-location: delivery-location,
          status: "pending",
          created-at: block-height,
          assigned-at: none,
          completed-at: none,
          estimated-distance: distance,
          delivery-fee: delivery-fee,
          priority: priority
        }
      )
      
      (var-set next-delivery-id (+ delivery-id u1))
      (var-set total-deliveries (+ (var-get total-deliveries) u1))
      
      (ok delivery-id)
    )
  )
)

;; Assign delivery to driver (can be called by driver or system)
(define-public (assign-delivery (delivery-id uint) (driver principal))
  (let (
    (delivery (unwrap! (map-get? Deliveries delivery-id) ERR_DELIVERY_NOT_FOUND))
    (driver-data (unwrap! (map-get? Drivers driver) ERR_DRIVER_NOT_FOUND))
  )
    (asserts! (is-eq (get status delivery) "pending") ERR_DELIVERY_ALREADY_ASSIGNED)
    (asserts! (get is-available driver-data) ERR_DRIVER_NOT_AVAILABLE)
    (asserts! (< (get current-deliveries driver-data) MAX_ACTIVE_DELIVERIES) ERR_MAX_DELIVERIES_REACHED)
    (asserts! (>= (get rating driver-data) MINIMUM_DRIVER_RATING) ERR_INSUFFICIENT_RATING)
    
    ;; Update delivery
    (map-set Deliveries delivery-id
      (merge delivery 
        {
          driver: (some driver),
          status: "assigned",
          assigned-at: (some block-height)
        }
      )
    )
    
    ;; Update driver
    (map-set Drivers driver
      (merge driver-data 
        {
          current-deliveries: (+ (get current-deliveries driver-data) u1),
          is-available: (< (+ (get current-deliveries driver-data) u1) MAX_ACTIVE_DELIVERIES)
        }
      )
    )
    
    (ok true)
  )
)

;; Mark delivery as completed
(define-public (complete-delivery (delivery-id uint))
  (let (
    (delivery (unwrap! (map-get? Deliveries delivery-id) ERR_DELIVERY_NOT_FOUND))
    (driver (unwrap! (get driver delivery) ERR_DRIVER_NOT_FOUND))
    (driver-data (unwrap! (map-get? Drivers driver) ERR_DRIVER_NOT_FOUND))
  )
    (asserts! (is-eq tx-sender driver) ERR_NOT_AUTHORIZED)
    (asserts! (is-eq (get status delivery) "assigned") ERR_INVALID_DELIVERY_STATUS)
    
    ;; Update delivery
    (map-set Deliveries delivery-id
      (merge delivery 
        {
          status: "completed",
          completed-at: (some block-height)
        }
      )
    )
    
    ;; Update driver
    (map-set Drivers driver
      (merge driver-data 
        {
          current-deliveries: (- (get current-deliveries driver-data) u1),
          total-deliveries-completed: (+ (get total-deliveries-completed driver-data) u1),
          earnings: (+ (get earnings driver-data) (get delivery-fee delivery)),
          is-available: true
        }
      )
    )
    
    ;; Update statistics
    (var-set total-completed-deliveries (+ (var-get total-completed-deliveries) u1))
    (var-set total-fees-collected (+ (var-get total-fees-collected) (get delivery-fee delivery)))
    
    (ok (get delivery-fee delivery))
  )
)

;; Rate a completed delivery
(define-public (rate-delivery 
    (delivery-id uint) 
    (customer-rating uint) 
    (driver-rating uint) 
    (restaurant-rating uint)
  )
  (let (
    (delivery (unwrap! (map-get? Deliveries delivery-id) ERR_DELIVERY_NOT_FOUND))
  )
    (asserts! (is-eq (get status delivery) "completed") ERR_INVALID_DELIVERY_STATUS)
    (asserts! (<= customer-rating u1000) ERR_INVALID_DELIVERY_STATUS)
    (asserts! (<= driver-rating u1000) ERR_INVALID_DELIVERY_STATUS)
    (asserts! (<= restaurant-rating u1000) ERR_INVALID_DELIVERY_STATUS)
    
    (let (
      (completed-time (unwrap! (get completed-at delivery) ERR_INVALID_DELIVERY_STATUS))
      (delivery-time (- completed-time (get created-at delivery)))
      (driver (unwrap! (get driver delivery) ERR_DRIVER_NOT_FOUND))
    )
      ;; Record rating
      (map-set DeliveryRatings delivery-id
        {
          customer-rating: customer-rating,
          driver-rating: driver-rating,
          restaurant-rating: restaurant-rating,
          delivery-time: delivery-time,
          rated-at: block-height
        }
      )
      
      ;; Update driver rating
      (update-driver-rating driver driver-rating)
      
      (ok true)
    )
  )
)

;; Optimize route for driver
(define-public (optimize-route (deliveries (list 5 uint)))
  (let (
    (driver-data (unwrap! (map-get? Drivers tx-sender) ERR_DRIVER_NOT_FOUND))
    (route-efficiency (calculate-route-efficiency tx-sender deliveries))
  )
    (asserts! (get is-available driver-data) ERR_DRIVER_NOT_AVAILABLE)
    
    ;; Calculate total route distance (simplified)
    (let (
      (total-distance (fold + deliveries u0))
      (estimated-completion (+ block-height (* (len deliveries) u10)))
    )
      (map-set RouteOptimization tx-sender
        {
          current-route: deliveries,
          route-distance: total-distance,
          estimated-completion: estimated-completion,
          route-efficiency: route-efficiency
        }
      )
      
      (ok route-efficiency)
    )
  )
)

;; Read-only Functions

(define-read-only (get-driver-info (driver principal))
  (map-get? Drivers driver)
)

(define-read-only (get-delivery-info (delivery-id uint))
  (map-get? Deliveries delivery-id)
)

(define-read-only (get-delivery-rating (delivery-id uint))
  (map-get? DeliveryRatings delivery-id)
)

(define-read-only (get-route-optimization (driver principal))
  (map-get? RouteOptimization driver)
)

(define-read-only (calculate-optimal-route (pickup-location { x: int, y: int }) (delivery-locations (list 10 { x: int, y: int })))
  (let (
    (total-locations (len delivery-locations))
  )
    (if (> total-locations u0)
      {
        optimized-route: delivery-locations,
        total-distance: (fold calculate-distance-sum delivery-locations u0),
        estimated-time: (* total-locations u15)
      }
      {
        optimized-route: (list),
        total-distance: u0,
        estimated-time: u0
      }
    )
  )
)

;; Helper function for fold operation
(define-private (calculate-distance-sum (location { x: int, y: int }) (acc uint))
  (+ acc (+ (to-uint (get x location)) (to-uint (get y location))))
)

(define-read-only (get-system-stats)
  {
    total-drivers: (var-get total-drivers),
    total-deliveries: (var-get total-deliveries),
    total-completed-deliveries: (var-get total-completed-deliveries),
    total-fees-collected: (var-get total-fees-collected),
    completion-rate: (if (> (var-get total-deliveries) u0)
                       (/ (* (var-get total-completed-deliveries) u100) (var-get total-deliveries))
                       u0
                     )
  }
)

(define-read-only (estimate-delivery-fee (pickup-location { x: int, y: int }) (delivery-location { x: int, y: int }) (priority uint))
  (let (
    (distance (calculate-distance pickup-location delivery-location))
  )
    (calculate-delivery-fee distance priority)
  )
)
