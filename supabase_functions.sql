-- Simple function to increment confirms for a flood
CREATE OR REPLACE FUNCTION increment_confirms(flood_id UUID)
RETURNS INTEGER AS $$
DECLARE
    new_confirms INTEGER;
BEGIN
    UPDATE public.floods 
    SET confirms = confirms + 1 
    WHERE id = flood_id 
    RETURNING confirms INTO new_confirms;
    
    RETURN COALESCE(new_confirms, 0);
END;
$$ LANGUAGE plpgsql;
