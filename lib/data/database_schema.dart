abstract final class DatabaseSchema {
  static const version = 3;

  static const createStatements = <String>[
    '''
    CREATE TABLE users (
      id TEXT NOT NULL PRIMARY KEY,
      email TEXT,
      role TEXT NOT NULL CHECK (role IN ('Staff', 'Manager'))
    )
    ''',
    '''
    CREATE TABLE locations (
      id TEXT NOT NULL PRIMARY KEY,
      name TEXT NOT NULL,
      address TEXT NOT NULL,
      server_version INTEGER NOT NULL DEFAULT 0 CHECK (server_version >= 0)
    )
    ''',
    '''
    CREATE TABLE products (
      id TEXT NOT NULL PRIMARY KEY,
      barcode TEXT NOT NULL UNIQUE,
      name TEXT NOT NULL,
      brand TEXT,
      category TEXT,
      image_url TEXT,
      price_piastres INTEGER NOT NULL
        CHECK (typeof(price_piastres) = 'integer' AND price_piastres > 0),
      low_stock_threshold INTEGER NOT NULL DEFAULT 0
        CHECK (typeof(low_stock_threshold) = 'integer' AND low_stock_threshold >= 0),
      server_version INTEGER NOT NULL DEFAULT 0 CHECK (server_version >= 0)
    )
    ''',
    '''
    CREATE TABLE stock_movements (
      id TEXT NOT NULL PRIMARY KEY,
      product_id TEXT NOT NULL REFERENCES products(id),
      type TEXT NOT NULL
        CHECK (type IN ('stock_in', 'stock_out', 'adjustment', 'transfer')),
      from_location_id TEXT REFERENCES locations(id),
      to_location_id TEXT REFERENCES locations(id),
      quantity INTEGER NOT NULL
        CHECK (typeof(quantity) = 'integer' AND quantity > 0),
      user_id TEXT NOT NULL REFERENCES users(id),
      occurred_at_utc_ms INTEGER NOT NULL,
      sync_status TEXT NOT NULL DEFAULT 'pending'
        CHECK (sync_status IN ('pending', 'synced', 'conflict')),
      CHECK (
        (type = 'stock_in' AND from_location_id IS NULL AND to_location_id IS NOT NULL)
        OR
        (type = 'stock_out' AND from_location_id IS NOT NULL AND to_location_id IS NULL)
        OR
        (type = 'adjustment' AND (
          (from_location_id IS NULL AND to_location_id IS NOT NULL)
          OR
          (from_location_id IS NOT NULL AND to_location_id IS NULL)
        ))
        OR
        (type = 'transfer' AND from_location_id IS NOT NULL
          AND to_location_id IS NOT NULL AND from_location_id <> to_location_id)
      )
    )
    ''',
    '''
    CREATE TABLE pending_changes (
      id TEXT NOT NULL PRIMARY KEY,
      entity_type TEXT NOT NULL
        CHECK (entity_type IN ('user', 'location', 'product', 'stock_movement')),
      entity_id TEXT NOT NULL,
      operation TEXT NOT NULL CHECK (operation IN ('upsert', 'delete')),
      payload_json TEXT NOT NULL,
      base_version INTEGER CHECK (base_version >= 0),
      queued_at_utc_ms INTEGER NOT NULL,
      status TEXT NOT NULL DEFAULT 'pending'
        CHECK (status IN ('pending', 'conflict')),
      CHECK (entity_type <> 'stock_movement' OR operation = 'upsert')
    )
    ''',
    '''
    CREATE TABLE api_cache (
      barcode TEXT NOT NULL PRIMARY KEY,
      response_json TEXT NOT NULL,
      fetched_at_utc_ms INTEGER NOT NULL
    )
    ''',
    '''
    CREATE INDEX idx_movements_product_date
    ON stock_movements (product_id, occurred_at_utc_ms DESC)
    ''',
    '''
    CREATE INDEX idx_movements_date ON stock_movements (occurred_at_utc_ms)
    ''',
    '''
    CREATE INDEX idx_movements_product_source
    ON stock_movements (product_id, from_location_id)
    ''',
    '''
    CREATE INDEX idx_movements_product_destination
    ON stock_movements (product_id, to_location_id)
    ''',
    '''
    CREATE INDEX idx_pending_changes_queue
    ON pending_changes (status, queued_at_utc_ms)
    ''',
  ];
}