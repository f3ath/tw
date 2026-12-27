ALTER TABLE services
ADD CONSTRAINT services_vehicle_date_key UNIQUE (vehicle_id, date);
