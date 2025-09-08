-- Create floods table (simple, no security)
CREATE TABLE IF NOT EXISTS public.floods (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    user_id UUID NOT NULL,
    lat DOUBLE PRECISION NOT NULL,
    lng DOUBLE PRECISION NOT NULL,
    severity TEXT NOT NULL CHECK (severity IN ('passable', 'blocked', 'severe')),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    confirms INTEGER DEFAULT 0,
    status TEXT DEFAULT 'active' CHECK (status IN ('active', 'resolved'))
);

-- Create index for better performance
CREATE INDEX IF NOT EXISTS idx_floods_location ON public.floods(lat, lng);
CREATE INDEX IF NOT EXISTS idx_floods_created_at ON public.floods(created_at);
