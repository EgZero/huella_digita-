--
-- PostgreSQL database dump
--

\restrict d6pxsTKChBzOadGXVIw2ggxo56FP1nh98CBPduJrilhYicsbM7q2bNLV9dFaVPL

-- Dumped from database version 16.15 (Ubuntu 16.15-0ubuntu0.24.04.1)
-- Dumped by pg_dump version 16.15 (Ubuntu 16.15-0ubuntu0.24.04.1)

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: bitacora_carga; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.bitacora_carga (
    id integer NOT NULL,
    momento timestamp with time zone DEFAULT now() NOT NULL,
    origen text NOT NULL,
    detalle text
);


--
-- Name: bitacora_carga_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.bitacora_carga_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: bitacora_carga_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.bitacora_carga_id_seq OWNED BY public.bitacora_carga.id;


--
-- Name: emision_anual; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.emision_anual (
    id integer NOT NULL,
    escenario text NOT NULL,
    iso3 character(3) NOT NULL,
    anio smallint NOT NULL,
    poblacion double precision,
    pib double precision,
    co2_mt double precision,
    co2_pc_t double precision,
    es_duplicado boolean DEFAULT false NOT NULL
);


--
-- Name: emision_anual_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.emision_anual_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: emision_anual_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.emision_anual_id_seq OWNED BY public.emision_anual.id;


--
-- Name: escenario_def; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.escenario_def (
    id text NOT NULL,
    titulo text NOT NULL,
    detalle text NOT NULL,
    orden smallint NOT NULL,
    min_productividad_usd_t double precision NOT NULL,
    max_co2_pc_t double precision NOT NULL,
    ventana_ini smallint NOT NULL,
    ventana_fin smallint NOT NULL,
    archivo_a text NOT NULL,
    archivo_b text NOT NULL
);


--
-- Name: pais; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.pais (
    iso3 character(3) NOT NULL,
    nombre text NOT NULL,
    subregion text NOT NULL,
    area_km2 double precision,
    capital text,
    sin_litoral boolean,
    lat double precision,
    lon double precision
);


--
-- Name: ranking_pais; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ranking_pais (
    escenario text NOT NULL,
    iso3 character(3) NOT NULL,
    co2_pc_prom_t double precision,
    productividad_usd_t double precision,
    cumple boolean,
    posicion smallint
);


--
-- Name: v_emision_limpia; Type: VIEW; Schema: public; Owner: -
--

CREATE VIEW public.v_emision_limpia AS
 SELECT id,
    escenario,
    iso3,
    anio,
    poblacion,
    pib,
    co2_mt,
    co2_pc_t,
    es_duplicado
   FROM public.emision_anual
  WHERE (NOT es_duplicado);


--
-- Name: v_perfil_pais; Type: VIEW; Schema: public; Owner: -
--

CREATE VIEW public.v_perfil_pais AS
 SELECT d.id AS escenario,
    p.iso3,
    p.nombre,
    p.subregion,
    avg(e.co2_pc_t) AS co2_pc_prom_t,
    (sum(e.pib) / (sum(e.co2_mt) * ('1000000'::numeric)::double precision)) AS productividad_usd_t,
    avg(e.co2_mt) AS co2_mt_anual,
    avg(e.poblacion) AS poblacion_prom,
    (((sum(e.pib) / (sum(e.co2_mt) * ('1000000'::numeric)::double precision)) >= d.min_productividad_usd_t) AND (avg(e.co2_pc_t) <= d.max_co2_pc_t)) AS cumple,
    row_number() OVER (PARTITION BY d.id ORDER BY (sum(e.pib) / sum(e.co2_mt)) DESC) AS posicion
   FROM ((public.escenario_def d
     JOIN public.v_emision_limpia e ON (((e.escenario = d.id) AND ((e.anio >= d.ventana_ini) AND (e.anio <= d.ventana_fin)))))
     JOIN public.pais p ON ((p.iso3 = e.iso3)))
  GROUP BY d.id, d.min_productividad_usd_t, d.max_co2_pc_t, p.iso3, p.nombre, p.subregion;


--
-- Name: v_resumen_escenario; Type: VIEW; Schema: public; Owner: -
--

CREATE VIEW public.v_resumen_escenario AS
 SELECT escenario,
    count(*) AS paises,
    count(*) FILTER (WHERE cumple) AS cumplen,
    round(((100.0 * (count(*) FILTER (WHERE cumple))::numeric) / (count(*))::numeric), 1) AS cumplimiento_pct,
    round((avg(productividad_usd_t))::numeric, 0) AS productividad_media,
    round((avg(co2_pc_prom_t))::numeric, 3) AS co2_pc_medio
   FROM public.v_perfil_pais
  GROUP BY escenario;


--
-- Name: bitacora_carga id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bitacora_carga ALTER COLUMN id SET DEFAULT nextval('public.bitacora_carga_id_seq'::regclass);


--
-- Name: emision_anual id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.emision_anual ALTER COLUMN id SET DEFAULT nextval('public.emision_anual_id_seq'::regclass);


--
-- Data for Name: bitacora_carga; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.bitacora_carga (id, momento, origen, detalle) VALUES (1, '2026-12-02 04:36:48.063828+00', 'cli', 'base: 561 filas A, 17 países, 6 cumplen; alteracion: 561 filas A, 17 países, 6 cumplen; duplicado: 563 filas A, 17 países, 6 cumplen');


--
-- Data for Name: emision_anual; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1, 'base', 'ARG', 1990, 32755907, 338751144000, 112.786, 3.443, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (2, 'base', 'ARG', 1991, 33230293, 376057930424, 118.606, 3.569, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (3, 'base', 'ARG', 1992, 33693532, 416679827242, 122.023, 3.622, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (4, 'base', 'ARG', 1993, 34152719, 444780261628, 119.575, 3.501, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (5, 'base', 'ARG', 1994, 34613492, 472926751991, 119.752, 3.46, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (6, 'base', 'ARG', 1995, 35070016, 461601030169, 126.764, 3.615, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (7, 'base', 'ARG', 1996, 35513795, 489406483416, 133.164, 3.75, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (8, 'base', 'ARG', 1997, 35947790, 531526379817, 138.365, 3.849, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (9, 'base', 'ARG', 1998, 36372862, 554567078807, 141.301, 3.885, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (10, 'base', 'ARG', 1999, 36794687, 538270560194, 150.232, 4.083, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (11, 'base', 'ARG', 2000, 37213986, 536480965694, 145.905, 3.921, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (12, 'base', 'ARG', 2001, 37624817, 514867255248, 134.015, 3.562, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (13, 'base', 'ARG', 2002, 38029345, 460558541367, 123.728, 3.253, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (14, 'base', 'ARG', 2003, 38424283, 503104157615, 133.571, 3.476, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (15, 'base', 'ARG', 2004, 38815915, 550306327169, 156.294, 4.027, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (16, 'base', 'ARG', 2005, 39216786, 601050418142, 160.684, 4.097, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (17, 'base', 'ARG', 2006, 39622113, 652296814311, 172.704, 4.359, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (18, 'base', 'ARG', 2007, 40016767, 714725198062, 172.291, 4.305, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (19, 'base', 'ARG', 2008, 40424151, 747157417513, 186.778, 4.62, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (20, 'base', 'ARG', 2009, 40854832, 705920838368, 177.781, 4.352, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (21, 'base', 'ARG', 2010, 41288694, 785785170150, 185.707, 4.498, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (22, 'base', 'ARG', 2011, 41730655, 837742673804, 188.263, 4.511, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (23, 'base', 'ARG', 2012, 42161718, 829147409948, 189.39, 4.492, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (24, 'base', 'ARG', 2013, 42582453, 849088398588, 188.474, 4.426, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (25, 'base', 'ARG', 2014, 43024071, 827750786191, 187.515, 4.358, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (26, 'base', 'ARG', 2015, 43477011, 850356641236, 190.77, 4.388, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (27, 'base', 'ARG', 2016, 43900312, 832669278245, 188.978, 4.305, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (28, 'base', 'ARG', 2017, 44288898, 856142153676, 185.992, 4.2, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (29, 'base', 'ARG', 2018, 44654876, 833736983405, 180.665, 4.046, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (30, 'base', 'ARG', 2019, 44973469, 817053926667, 178.894, 3.978, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (31, 'base', 'ARG', 2020, 45191960, 735814250460, 162.88, 3.604, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (32, 'base', 'ARG', 2021, 45312282, 812324184006, 188.674, 4.164, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (33, 'base', 'ARG', 2022, 45407904, 854914363923, 186.453, 4.106, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (34, 'base', 'BOL', 1990, 7130143, 23021797458, 10.047, 1.409, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (35, 'base', 'BOL', 1991, 7280294, 24300991136, 10.531, 1.447, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (36, 'base', 'BOL', 1992, 7430337, 24762215565, 11.054, 1.488, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (37, 'base', 'BOL', 1993, 7579196, 25872205207, 11.573, 1.527, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (38, 'base', 'BOL', 1994, 7727320, 27129137815, 9.668, 1.251, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (39, 'base', 'BOL', 1995, 7874676, 28456929800, 9.052, 1.15, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (40, 'base', 'BOL', 1996, 8021742, 29770158709, 10.053, 1.253, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (41, 'base', 'BOL', 1997, 8167911, 31321344983, 11.766, 1.441, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (42, 'base', 'BOL', 1998, 8313400, 32973947605, 11.286, 1.358, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (43, 'base', 'BOL', 1999, 8459810, 33199090219, 10.98, 1.298, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (44, 'base', 'BOL', 2000, 8606330, 34126236477, 8.486, 0.986, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (45, 'base', 'BOL', 2001, 8752740, 34794954024, 8.8, 1.005, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (46, 'base', 'BOL', 2002, 8900358, 35770128530, 10.463, 1.176, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (47, 'base', 'BOL', 2003, 9050703, 36849589696, 11.034, 1.219, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (48, 'base', 'BOL', 2004, 9204297, 38518211935, 11.106, 1.207, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (49, 'base', 'BOL', 2005, 9360758, 40366066215, 12.366, 1.321, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (50, 'base', 'BOL', 2006, 9521685, 42467223163, 12.453, 1.308, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (51, 'base', 'BOL', 2007, 9685960, 44577390720, 12.81, 1.322, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (52, 'base', 'BOL', 2008, 9850859, 47500614555, 13.075, 1.327, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (53, 'base', 'BOL', 2009, 10016279, 49290119749, 13.692, 1.367, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (54, 'base', 'BOL', 2010, 10182345, 51541502268, 14.871, 1.46, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (55, 'base', 'BOL', 2011, 10348931, 54437027542, 16.085, 1.554, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (56, 'base', 'BOL', 2012, 10515814, 57225289193, 17.576, 1.671, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (57, 'base', 'BOL', 2013, 10682612, 61114326124, 17.819, 1.668, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (58, 'base', 'BOL', 2014, 10848889, 64451770571, 19.926, 1.837, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (59, 'base', 'BOL', 2015, 11014707, 67582198248, 19.919, 1.808, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (60, 'base', 'BOL', 2016, 11180020, 70463901130, 21.374, 1.912, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (61, 'base', 'BOL', 2017, 11344591, 73419862854, 22.263, 1.962, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (62, 'base', 'BOL', 2018, 11508370, 76521114837, 22.609, 1.965, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (63, 'base', 'BOL', 2019, 11671386, 78217588630, 22.668, 1.942, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (64, 'base', 'BOL', 2020, 11816301, 71382934039, 18.341, 1.552, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (65, 'base', 'BOL', 2021, 11937369, 75741579784, 21.778, 1.824, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (66, 'base', 'BOL', 2022, 12077156, 78165311428, 23.416, 1.939, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (67, 'base', 'BRA', 1990, 149143223, 1185475140000, 218.658, 1.466, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (68, 'base', 'BRA', 1991, 151724253, 1213090136106, 229.394, 1.512, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (69, 'base', 'BRA', 1992, 154275077, 1221828516629, 233.601, 1.514, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (70, 'base', 'BRA', 1993, 156794574, 1298220757545, 244.306, 1.558, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (71, 'base', 'BRA', 1994, 159265011, 1391783970549, 254.002, 1.595, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (72, 'base', 'BRA', 1995, 161735079, 1468835128486, 268.678, 1.661, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (73, 'base', 'BRA', 1996, 164202549, 1520364859776, 289.311, 1.762, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (74, 'base', 'BRA', 1997, 166661662, 1591956040321, 306.949, 1.842, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (75, 'base', 'BRA', 1998, 169159651, 1617675773756, 317.359, 1.876, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (76, 'base', 'BRA', 1999, 171641544, 1645887982219, 327.256, 1.907, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (77, 'base', 'BRA', 2000, 174018278, 1739728033832, 340.183, 1.955, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (78, 'base', 'BRA', 2001, 176301201, 1785513006345, 346.166, 1.963, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (79, 'base', 'BRA', 2002, 178503485, 1861742323845, 347.765, 1.948, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (80, 'base', 'BRA', 2003, 180622688, 1904932706436, 344.645, 1.908, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (81, 'base', 'BRA', 2004, 182675144, 2038447931287, 361.434, 1.979, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (82, 'base', 'BRA', 2005, 184688101, 2129214530430, 364.371, 1.973, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (83, 'base', 'BRA', 2006, 186653099, 2240805319046, 368.871, 1.976, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (84, 'base', 'BRA', 2007, 188552311, 2405626901513, 390.573, 2.071, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (85, 'base', 'BRA', 2008, 190367297, 2559842659987, 412.638, 2.168, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (86, 'base', 'BRA', 2009, 192079958, 2589568436235, 389.775, 2.029, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (87, 'base', 'BRA', 2010, 193701931, 2820492538862, 440.269, 2.273, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (88, 'base', 'BRA', 2011, 195284736, 2968455007203, 461.911, 2.365, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (89, 'base', 'BRA', 2012, 196876113, 3025484250011, 497.468, 2.527, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (90, 'base', 'BRA', 2013, 198478290, 3116394665745, 531.569, 2.678, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (91, 'base', 'BRA', 2014, 200085126, 3132099937531, 556.526, 2.781, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (92, 'base', 'BRA', 2015, 201675534, 3021043246476, 528.174, 2.619, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (93, 'base', 'BRA', 2016, 203218108, 2922076150345, 491.745, 2.42, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (94, 'base', 'BRA', 2017, 204703440, 2960731613785, 497.152, 2.429, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (95, 'base', 'BRA', 2018, 206107265, 3013541086239, 476.437, 2.312, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (96, 'base', 'BRA', 2019, 207455459, 3050327159562, 476.73, 2.298, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (97, 'base', 'BRA', 2020, 208660845, 2950377451264, 445.645, 2.136, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (98, 'base', 'BRA', 2021, 209550291, 3097565215045, 496.151, 2.368, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (99, 'base', 'BRA', 2022, 210306411, 3187412907763, 480.648, 2.285, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (100, 'base', 'CHL', 1990, 13437181, 133955187000, 33.095, 2.463, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (101, 'base', 'CHL', 1991, 13662482, 143694660776, 31.207, 2.284, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (102, 'base', 'CHL', 1992, 13884579, 160277244361, 32.305, 2.327, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (103, 'base', 'CHL', 1993, 14102276, 170385338997, 34.321, 2.434, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (104, 'base', 'CHL', 1994, 14316263, 178942754051, 38.404, 2.683, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (105, 'base', 'CHL', 1995, 14527382, 196694148759, 41.834, 2.88, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (106, 'base', 'CHL', 1996, 14734049, 209865805164, 48.648, 3.302, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (107, 'base', 'CHL', 1997, 14932436, 222279419403, 56.305, 3.771, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (108, 'base', 'CHL', 1998, 15127799, 227977542773, 57.738, 3.817, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (109, 'base', 'CHL', 1999, 15319311, 224771940848, 61.811, 4.035, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (110, 'base', 'CHL', 2000, 15503638, 233340518904, 58.591, 3.779, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (111, 'base', 'CHL', 2001, 15683852, 239642803054, 53.014, 3.38, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (112, 'base', 'CHL', 2002, 15857926, 243288829547, 54.971, 3.466, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (113, 'base', 'CHL', 2003, 16024755, 250723122339, 55.533, 3.465, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (114, 'base', 'CHL', 2004, 16187324, 264146071325, 59.653, 3.685, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (115, 'base', 'CHL', 2005, 16348780, 278000705012, 61.296, 3.749, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (116, 'base', 'CHL', 2006, 16509195, 293258343549, 64.209, 3.889, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (117, 'base', 'CHL', 2007, 16671571, 305709457316, 70.634, 4.237, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (118, 'base', 'CHL', 2008, 16838987, 314032357531, 70.696, 4.198, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (119, 'base', 'CHL', 2009, 17009730, 306660166266, 65.861, 3.872, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (120, 'base', 'CHL', 2010, 17181463, 321457401232, 71.465, 4.159, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (121, 'base', 'CHL', 2011, 17351810, 338708860136, 78.35, 4.515, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (122, 'base', 'CHL', 2012, 17519116, 359556383692, 79.588, 4.543, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (123, 'base', 'CHL', 2013, 17687006, 371454072393, 81.596, 4.613, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (124, 'base', 'CHL', 2014, 17864192, 378114271615, 77.773, 4.354, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (125, 'base', 'CHL', 2015, 18047630, 386251266445, 81.812, 4.533, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (126, 'base', 'CHL', 2016, 18267225, 393022253885, 84.509, 4.626, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (127, 'base', 'CHL', 2017, 18558868, 398359518680, 84.453, 4.551, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (128, 'base', 'CHL', 2018, 18893185, 414254051745, 84.689, 4.483, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (129, 'base', 'CHL', 2019, 19197748, 417331966568, 92.013, 4.793, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (130, 'base', 'CHL', 2020, 19370621, 391686945225, 80.612, 4.162, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (131, 'base', 'CHL', 2021, 19456323, 437659188270, 83.992, 4.317, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (132, 'base', 'CHL', 2022, 19553033, 448338105532, 82.676, 4.228, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (133, 'base', 'COL', 1990, 32440064, 253538201000, 56.062, 1.728, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (134, 'base', 'COL', 1991, 33098373, 259415683485, 55.862, 1.688, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (135, 'base', 'COL', 1992, 33760571, 270562880339, 60.461, 1.791, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (136, 'base', 'COL', 1993, 34441479, 286025318326, 62.374, 1.811, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (137, 'base', 'COL', 1994, 35127408, 300636179033, 65.772, 1.872, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (138, 'base', 'COL', 1995, 35804670, 316101744239, 62.131, 1.735, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (139, 'base', 'COL', 1996, 36462740, 322403822039, 62.387, 1.711, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (140, 'base', 'COL', 1997, 37121155, 333997136300, 67.968, 1.831, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (141, 'base', 'COL', 1998, 37792169, 335365604121, 68.359, 1.809, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (142, 'base', 'COL', 1999, 38454861, 321583145089, 57.975, 1.508, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (143, 'base', 'COL', 2000, 39089939, 330615619673, 58.939, 1.508, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (144, 'base', 'COL', 2001, 39709263, 336096684249, 59.191, 1.491, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (145, 'base', 'COL', 2002, 40324684, 344517683680, 58.036, 1.439, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (146, 'base', 'COL', 2003, 40937426, 357889195415, 59.588, 1.456, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (147, 'base', 'COL', 2004, 41543177, 376728225954, 56.9, 1.37, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (148, 'base', 'COL', 2005, 42128978, 394076061209, 62.66, 1.487, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (149, 'base', 'COL', 2006, 42691081, 420283862175, 65.071, 1.524, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (150, 'base', 'COL', 2007, 43235374, 448731322364, 62.059, 1.435, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (151, 'base', 'COL', 2008, 43758805, 464038717488, 69.008, 1.577, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (152, 'base', 'COL', 2009, 44271543, 471326580093, 73.907, 1.669, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (153, 'base', 'COL', 2010, 44777325, 489870174161, 77.516, 1.731, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (154, 'base', 'COL', 2011, 45259614, 521323240921, 77.496, 1.712, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (155, 'base', 'COL', 2012, 45715807, 541722649583, 80.583, 1.763, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (156, 'base', 'COL', 2013, 46151583, 569534665242, 87.525, 1.896, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (157, 'base', 'COL', 2014, 46565426, 595158021031, 94.171, 2.022, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (158, 'base', 'COL', 2015, 46969938, 612750891790, 92.911, 1.978, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (159, 'base', 'COL', 2016, 47437513, 625545111723, 94.734, 1.997, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (160, 'base', 'COL', 2017, 48131076, 634046295892, 74.44, 1.547, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (161, 'base', 'COL', 2018, 49024463, 650303209362, 89.217, 1.82, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (162, 'base', 'COL', 2019, 49907987, 671028388046, 101.932, 2.042, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (163, 'base', 'COL', 2020, 50629997, 622365414246, 93.629, 1.849, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (164, 'base', 'COL', 2021, 51188174, 690925195330, 103.415, 2.02, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (165, 'base', 'COL', 2022, 51737944, 742716953392, 101.544, 1.963, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (166, 'base', 'CRI', 1990, 3121707, 22906633594, 3.019, 0.967, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (167, 'base', 'CRI', 1991, 3202182, 23392535070, 3.315, 1.035, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (168, 'base', 'CRI', 1992, 3284261, 25455642664, 3.762, 1.146, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (169, 'base', 'CRI', 1993, 3367436, 27068748885, 3.885, 1.154, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (170, 'base', 'CRI', 1994, 3451122, 28250615652, 5.191, 1.504, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (171, 'base', 'CRI', 1995, 3535179, 29404437442, 4.793, 1.356, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (172, 'base', 'CRI', 1996, 3619012, 29695504987, 4.698, 1.298, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (173, 'base', 'CRI', 1997, 3701713, 31327517132, 4.905, 1.325, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (174, 'base', 'CRI', 1998, 3782840, 33453800269, 5.162, 1.365, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (175, 'base', 'CRI', 1999, 3862103, 34758013094, 5.365, 1.389, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (176, 'base', 'CRI', 2000, 3937737, 36043077867, 5.429, 1.379, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (177, 'base', 'CRI', 2001, 4008951, 37338984417, 5.689, 1.419, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (178, 'base', 'CRI', 2002, 4075710, 38566391693, 6.324, 1.552, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (179, 'base', 'CRI', 2003, 4138791, 40104618605, 6.643, 1.605, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (180, 'base', 'CRI', 2004, 4200079, 41810218746, 6.7, 1.595, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (181, 'base', 'CRI', 2005, 4261240, 43414436973, 6.4, 1.502, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (182, 'base', 'CRI', 2006, 4321337, 46549505108, 7.041, 1.629, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (183, 'base', 'CRI', 2007, 4380250, 50253055044, 7.674, 1.752, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (184, 'base', 'CRI', 2008, 4440058, 52514579539, 7.767, 1.749, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (185, 'base', 'CRI', 2009, 4499788, 51990443852, 7.547, 1.677, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (186, 'base', 'CRI', 2010, 4555965, 54669051273, 7.577, 1.663, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (187, 'base', 'CRI', 2011, 4609834, 56719502938, 7.374, 1.6, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (188, 'base', 'CRI', 2012, 4663930, 59489116143, 7.348, 1.576, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (189, 'base', 'CRI', 2013, 4716153, 60973369897, 7.726, 1.638, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (190, 'base', 'CRI', 2014, 4767126, 63133053443, 7.827, 1.642, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (191, 'base', 'CRI', 2015, 4818045, 65438671759, 7.457, 1.548, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (192, 'base', 'CRI', 2016, 4867003, 68189707920, 8.068, 1.658, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (193, 'base', 'CRI', 2017, 4913177, 71025038908, 8.219, 1.673, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (194, 'base', 'CRI', 2018, 4957813, 72883048113, 8.19, 1.652, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (195, 'base', 'CRI', 2019, 4999549, 74645366733, 7.841, 1.568, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (196, 'base', 'CRI', 2020, 5034323, 71455765338, 7.059, 1.402, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (197, 'base', 'CRI', 2021, 5059991, 77015741091, 8.037, 1.588, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (198, 'base', 'CRI', 2022, 5081764, 80345898158, 8.346, 1.642, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (199, 'base', 'ECU', 1990, 10473674, 64188502782, 18.3, 1.747, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (200, 'base', 'ECU', 1991, 10702377, 67933582437, 18.386, 1.718, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (201, 'base', 'ECU', 1992, 10930128, 70873835048, 19.414, 1.776, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (202, 'base', 'ECU', 1993, 11154283, 72804333284, 18.021, 1.616, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (203, 'base', 'ECU', 1994, 11372197, 76428090430, 14.562, 1.28, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (204, 'base', 'ECU', 1995, 11590519, 78692037555, 22.042, 1.902, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (205, 'base', 'ECU', 1996, 11810954, 80612101466, 25.139, 2.128, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (206, 'base', 'ECU', 1997, 12031129, 84682917021, 21.707, 1.804, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (207, 'base', 'ECU', 1998, 12251188, 88055994335, 23.264, 1.899, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (208, 'base', 'ECU', 1999, 12470800, 84464765477, 22.195, 1.78, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (209, 'base', 'ECU', 2000, 12689215, 85978888021, 21.191, 1.67, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (210, 'base', 'ECU', 2001, 12910736, 90060703680, 23.732, 1.838, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (211, 'base', 'ECU', 2002, 13138473, 94404507340, 25.312, 1.927, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (212, 'base', 'ECU', 2003, 13372304, 97642542688, 27.692, 2.071, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (213, 'base', 'ECU', 2004, 13608700, 106393261231, 30.354, 2.23, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (214, 'base', 'ECU', 2005, 13846162, 112798230080, 31.788, 2.296, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (215, 'base', 'ECU', 2006, 14086138, 118581678982, 31.002, 2.201, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (216, 'base', 'ECU', 2007, 14328783, 122016284055, 35.18, 2.455, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (217, 'base', 'ECU', 2008, 14575201, 130654762337, 31.253, 2.144, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (218, 'base', 'ECU', 2009, 14825960, 132310294703, 34.507, 2.327, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (219, 'base', 'ECU', 2010, 15076697, 137913290159, 37.308, 2.475, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (220, 'base', 'ECU', 2011, 15326232, 149795272280, 37.358, 2.438, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (221, 'base', 'ECU', 2012, 15572195, 158246726051, 35.875, 2.304, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (222, 'base', 'ECU', 2013, 15807132, 166075183974, 38.24, 2.419, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (223, 'base', 'ECU', 2014, 16035127, 172367775440, 42.258, 2.635, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (224, 'base', 'ECU', 2015, 16266229, 172538423301, 40.116, 2.466, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (225, 'base', 'ECU', 2016, 16505142, 170423090933, 38.291, 2.32, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (226, 'base', 'ECU', 2017, 16759515, 174458721084, 38.247, 2.282, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (227, 'base', 'ECU', 2018, 17049542, 176707497535, 37.808, 2.218, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (228, 'base', 'ECU', 2019, 17340017, 176728682555, 39.532, 2.28, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (229, 'base', 'ECU', 2020, 17546058, 162965075602, 31.521, 1.796, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (230, 'base', 'ECU', 2021, 17682454, 169866634253, 37.422, 2.116, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (231, 'base', 'ECU', 2022, 17823900, 175028884708, 40.377, 2.265, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (232, 'base', 'SLV', 1990, 5399728, 17260964768, 2.522, 0.467, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (233, 'base', 'SLV', 1991, 5495081, 18153449125, 3.201, 0.582, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (234, 'base', 'SLV', 1992, 5585611, 19825256603, 3.357, 0.601, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (235, 'base', 'SLV', 1993, 5659959, 21604952339, 4.014, 0.709, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (236, 'base', 'SLV', 1994, 5714138, 23258530978, 4.531, 0.793, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (237, 'base', 'SLV', 1995, 5762135, 25119269330, 5.019, 0.871, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (238, 'base', 'SLV', 1996, 5805286, 25931149474, 4.447, 0.766, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (239, 'base', 'SLV', 1997, 5844578, 27444887250, 5.431, 0.929, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (240, 'base', 'SLV', 1998, 5880786, 28907125564, 5.744, 0.977, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (241, 'base', 'SLV', 1999, 5913908, 30355223155, 5.6, 0.947, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (242, 'base', 'SLV', 2000, 5943363, 31478454275, 5.677, 0.955, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (243, 'base', 'SLV', 2001, 5968058, 32499941192, 5.859, 0.982, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (244, 'base', 'SLV', 2002, 5986629, 33751219265, 6.065, 1.013, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (245, 'base', 'SLV', 2003, 5998597, 35029541311, 6.422, 1.071, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (246, 'base', 'SLV', 2004, 6004673, 36185189370, 6.238, 1.039, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (247, 'base', 'SLV', 2005, 6005583, 38001442916, 6.287, 1.047, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (248, 'base', 'SLV', 2006, 6002321, 40054319005, 6.711, 1.118, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (249, 'base', 'SLV', 2007, 6009820, 42202462933, 6.845, 1.139, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (250, 'base', 'SLV', 2008, 6029302, 43393063628, 6.407, 1.063, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (251, 'base', 'SLV', 2009, 6048284, 42668179532, 6.305, 1.042, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (252, 'base', 'SLV', 2010, 6068253, 43862777197, 6.301, 1.038, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (253, 'base', 'SLV', 2011, 6090128, 45520507146, 6.492, 1.066, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (254, 'base', 'SLV', 2012, 6113977, 46608113564, 6.484, 1.061, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (255, 'base', 'SLV', 2013, 6138845, 48017379514, 6.076, 0.99, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (256, 'base', 'SLV', 2014, 6162952, 49026874064, 6.146, 0.997, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (257, 'base', 'SLV', 2015, 6183675, 50319726389, 6.663, 1.077, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (258, 'base', 'SLV', 2016, 6200808, 51794877474, 6.59, 1.063, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (259, 'base', 'SLV', 2017, 6213538, 53295513328, 5.96, 0.959, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (260, 'base', 'SLV', 2018, 6219803, 55053057931, 6.467, 1.04, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (261, 'base', 'SLV', 2019, 6222316, 56393644127, 7.656, 1.23, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (262, 'base', 'SLV', 2020, 6234679, 51960808936, 6.192, 0.993, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (263, 'base', 'SLV', 2021, 6255780, 57771997522, 7.088, 1.133, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (264, 'base', 'SLV', 2022, 6280316, 59270934820, 8.016, 1.276, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (265, 'base', 'GTM', 1990, 9024775, 46309390000, 4.716, 0.523, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (266, 'base', 'GTM', 1991, 9272592, 47626497282, 4.815, 0.519, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (267, 'base', 'GTM', 1992, 9522265, 50269786731, 5.846, 0.614, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (268, 'base', 'GTM', 1993, 9779760, 52486732016, 5.619, 0.575, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (269, 'base', 'GTM', 1994, 10043713, 54315587488, 6.683, 0.665, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (270, 'base', 'GTM', 1995, 10312999, 56765526295, 7.132, 0.692, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (271, 'base', 'GTM', 1996, 10583528, 58480373177, 6.554, 0.619, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (272, 'base', 'GTM', 1997, 10857754, 61054671663, 7.475, 0.688, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (273, 'base', 'GTM', 1998, 11139147, 64142605771, 8.646, 0.776, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (274, 'base', 'GTM', 1999, 11422977, 66910781466, 8.984, 0.786, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (275, 'base', 'GTM', 2000, 11697592, 68731616093, 9.771, 0.835, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (276, 'base', 'GTM', 2001, 11969423, 70402333033, 10.191, 0.851, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (277, 'base', 'GTM', 2002, 12246923, 73303957428, 10.723, 0.876, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (278, 'base', 'GTM', 2003, 12525843, 75388396403, 10.474, 0.836, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (279, 'base', 'GTM', 2004, 12807409, 78142886190, 11.104, 0.867, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (280, 'base', 'GTM', 2005, 13087637, 80920955084, 12.046, 0.92, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (281, 'base', 'GTM', 2006, 13367455, 85238080655, 12.187, 0.912, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (282, 'base', 'GTM', 2007, 13652042, 90511916055, 12.117, 0.888, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (283, 'base', 'GTM', 2008, 13935172, 93386251977, 10.735, 0.77, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (284, 'base', 'GTM', 2009, 14215614, 93773785204, 11.725, 0.825, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (285, 'base', 'GTM', 2010, 14500118, 96390296358, 10.817, 0.746, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (286, 'base', 'GTM', 2011, 14792123, 100335200000, 10.979, 0.742, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (287, 'base', 'GTM', 2012, 15089639, 103492749162, 11.332, 0.751, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (288, 'base', 'GTM', 2013, 15387339, 107099471666, 12.472, 0.811, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (289, 'base', 'GTM', 2014, 15681725, 111858970345, 13.393, 0.854, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (290, 'base', 'GTM', 2015, 15971745, 116436247567, 15.405, 0.965, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (291, 'base', 'GTM', 2016, 16268761, 119554400888, 16.477, 1.013, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (292, 'base', 'GTM', 2017, 16567363, 123236680953, 16.943, 1.023, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (293, 'base', 'GTM', 2018, 16845688, 127435350812, 18.278, 1.085, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (294, 'base', 'GTM', 2019, 17103803, 132535316516, 19.228, 1.124, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (295, 'base', 'GTM', 2020, 17357331, 130197392340, 17.126, 0.987, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (296, 'base', 'GTM', 2021, 17598652, 140588440273, 19.957, 1.134, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (297, 'base', 'GTM', 2022, 17847877, 146224632616, 18.788, 1.053, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (298, 'base', 'HND', 1990, 4980493, 14201085625, 2.503, 0.503, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (299, 'base', 'HND', 1991, 5123797, 14777670050, 2.508, 0.49, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (300, 'base', 'HND', 1992, 5271437, 15733343099, 2.831, 0.537, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (301, 'base', 'HND', 1993, 5423253, 16847892598, 3.009, 0.555, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (302, 'base', 'HND', 1994, 5579247, 16756478908, 3.372, 0.604, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (303, 'base', 'HND', 1995, 5739636, 17579243982, 3.935, 0.686, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (304, 'base', 'HND', 1996, 5903962, 18358896091, 3.866, 0.655, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (305, 'base', 'HND', 1997, 6071458, 19427979548, 4.015, 0.661, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (306, 'base', 'HND', 1998, 6234436, 20150664632, 4.86, 0.78, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (307, 'base', 'HND', 1999, 6400470, 19928432930, 4.797, 0.749, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (308, 'base', 'HND', 2000, 6577781, 21239307387, 5.025, 0.764, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (309, 'base', 'HND', 2001, 6757992, 21992955509, 5.671, 0.839, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (310, 'base', 'HND', 2002, 6938866, 22983633152, 5.935, 0.855, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (311, 'base', 'HND', 2003, 7119213, 24205428089, 6.683, 0.939, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (312, 'base', 'HND', 2004, 7299003, 25910108120, 7.206, 0.987, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (313, 'base', 'HND', 2005, 7478362, 27704981594, 6.837, 0.914, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (314, 'base', 'HND', 2006, 7656832, 29769398424, 7.698, 1.005, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (315, 'base', 'HND', 2007, 7834806, 31871721735, 8.216, 1.049, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (316, 'base', 'HND', 2008, 8012590, 33484306097, 8.533, 1.065, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (317, 'base', 'HND', 2009, 8189904, 32923391943, 8.03, 0.981, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (318, 'base', 'HND', 2010, 8365881, 34409603132, 8.107, 0.969, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (319, 'base', 'HND', 2011, 8540587, 35990758725, 8.857, 1.037, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (320, 'base', 'HND', 2012, 8715081, 37443688294, 9.108, 1.045, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (321, 'base', 'HND', 2013, 8889276, 38446700070, 9.328, 1.049, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (322, 'base', 'HND', 2014, 9063127, 39484545761, 9.503, 1.049, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (323, 'base', 'HND', 2015, 9237306, 40757802007, 10.898, 1.18, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (324, 'base', 'HND', 2016, 9412380, 42125312119, 9.861, 1.048, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (325, 'base', 'HND', 2017, 9588144, 43936103834, 9.997, 1.043, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (326, 'base', 'HND', 2018, 9765209, 45477892182, 9.741, 0.997, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (327, 'base', 'HND', 2019, 9943637, 46684518271, 10.877, 1.094, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (328, 'base', 'HND', 2020, 10119638, 42499283305, 10.036, 0.992, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (329, 'base', 'HND', 2021, 10289881, 47826185166, 11.117, 1.08, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (330, 'base', 'HND', 2022, 10463880, 49738252980, 11.898, 1.137, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (331, 'base', 'MEX', 1990, 82820170, 823577476195, 314.822, 3.801, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (332, 'base', 'MEX', 1991, 84430565, 865148747123, 327.336, 3.877, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (333, 'base', 'MEX', 1992, 86044806, 902108311201, 331.101, 3.848, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (334, 'base', 'MEX', 1993, 87653817, 925343285645, 335.879, 3.832, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (335, 'base', 'MEX', 1994, 89259202, 972991932169, 350.446, 3.926, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (336, 'base', 'MEX', 1995, 90862449, 916478942218, 330.121, 3.633, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (337, 'base', 'MEX', 1996, 92452700, 971219776949, 341.203, 3.691, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (338, 'base', 'MEX', 1997, 94021204, 1045710706219, 362.235, 3.853, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (339, 'base', 'MEX', 1998, 95575242, 1105636637948, 380.105, 3.977, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (340, 'base', 'MEX', 1999, 97115710, 1156619631372, 384.472, 3.959, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (341, 'base', 'MEX', 2000, 98625553, 1241194674661, 390.054, 3.955, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (342, 'base', 'MEX', 2001, 100099101, 1251502726420, 406.426, 4.06, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (343, 'base', 'MEX', 2002, 101548627, 1275458026881, 409.121, 4.029, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (344, 'base', 'MEX', 2003, 102978517, 1306677417369, 435.012, 4.224, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (345, 'base', 'MEX', 2004, 104394131, 1373060298988, 437.54, 4.191, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (346, 'base', 'MEX', 2005, 105811504, 1427140428046, 462.684, 4.373, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (347, 'base', 'MEX', 2006, 107253666, 1510732401129, 473.768, 4.417, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (348, 'base', 'MEX', 2007, 108774356, 1572479287017, 473.973, 4.357, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (349, 'base', 'MEX', 2008, 110374286, 1607479004533, 473.128, 4.287, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (350, 'base', 'MEX', 2009, 111999720, 1543820957956, 459.458, 4.102, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (351, 'base', 'MEX', 2010, 113623898, 1638271507559, 456.992, 4.022, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (352, 'base', 'MEX', 2011, 115243503, 1716088331953, 483.652, 4.197, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (353, 'base', 'MEX', 2012, 116818208, 1774999946047, 501.196, 4.29, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (354, 'base', 'MEX', 2013, 118343572, 1803059285337, 496.361, 4.194, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (355, 'base', 'MEX', 2014, 119784265, 1854551091374, 485.79, 4.056, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (356, 'base', 'MEX', 2015, 121072310, 1916008739051, 481.874, 3.98, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (357, 'base', 'MEX', 2016, 122251344, 1961906742138, 482.488, 3.947, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (358, 'base', 'MEX', 2017, 123400052, 2007719438156, 466.95, 3.784, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (359, 'base', 'MEX', 2018, 124573713, 2051539127317, 472.169, 3.79, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (360, 'base', 'MEX', 2019, 125762978, 2047701179708, 472.84, 3.76, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (361, 'base', 'MEX', 2020, 126799053, 1880176557054, 431.898, 3.406, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (362, 'base', 'MEX', 2021, 127648151, 1973141022977, 453.187, 3.55, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (363, 'base', 'MEX', 2022, 128613116, 2033437602787, 464.296, 3.61, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (364, 'base', 'NIC', 1990, 4162566, 8348404000, 2.057, 0.494, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (365, 'base', 'NIC', 1991, 4259636, 8483399893, 1.992, 0.468, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (366, 'base', 'NIC', 1992, 4357031, 8668809931, 2.377, 0.546, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (367, 'base', 'NIC', 1993, 4453733, 8788659513, 2.283, 0.513, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (368, 'base', 'NIC', 1994, 4549317, 9239788720, 2.518, 0.553, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (369, 'base', 'NIC', 1995, 4642933, 9966535313, 2.758, 0.594, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (370, 'base', 'NIC', 1996, 4729979, 10785595274, 2.849, 0.602, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (371, 'base', 'NIC', 1997, 4809574, 11415412840, 3.115, 0.648, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (372, 'base', 'NIC', 1998, 4883659, 12049925222, 3.408, 0.698, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (373, 'base', 'NIC', 1999, 4954021, 13130550582, 3.623, 0.731, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (374, 'base', 'NIC', 2000, 5022636, 13909591678, 3.735, 0.744, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (375, 'base', 'NIC', 2001, 5087827, 14579899402, 3.935, 0.773, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (376, 'base', 'NIC', 2002, 5149914, 14954188068, 4.001, 0.777, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (377, 'base', 'NIC', 2003, 5210970, 15599450900, 4.347, 0.834, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (378, 'base', 'NIC', 2004, 5272909, 16722815302, 4.403, 0.835, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (379, 'base', 'NIC', 2005, 5342108, 17753885555, 4.29, 0.803, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (380, 'base', 'NIC', 2006, 5418857, 18819405708, 4.443, 0.82, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (381, 'base', 'NIC', 2007, 5497247, 20171035929, 4.576, 0.832, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (382, 'base', 'NIC', 2008, 5576597, 21118480099, 4.386, 0.787, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (383, 'base', 'NIC', 2009, 5656602, 20900358446, 4.472, 0.791, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (384, 'base', 'NIC', 2010, 5737451, 21950676457, 4.49, 0.783, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (385, 'base', 'NIC', 2011, 5819051, 23734874000, 4.829, 0.83, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (386, 'base', 'NIC', 2012, 5901290, 25065728000, 4.578, 0.776, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (387, 'base', 'NIC', 2013, 5983852, 26206803000, 4.63, 0.774, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (388, 'base', 'NIC', 2014, 6066493, 27402565000, 4.764, 0.785, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (389, 'base', 'NIC', 2015, 6149417, 28748328000, 5.46, 0.888, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (390, 'base', 'NIC', 2016, 6232664, 29929662026, 5.433, 0.872, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (391, 'base', 'NIC', 2017, 6316235, 31179621906, 5.481, 0.868, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (392, 'base', 'NIC', 2018, 6400074, 30002714290, 5.218, 0.815, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (393, 'base', 'NIC', 2019, 6483660, 29133575354, 5.282, 0.815, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (394, 'base', 'NIC', 2020, 6565267, 28619004754, 4.772, 0.727, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (395, 'base', 'NIC', 2021, 6644745, 31580275032, 5.332, 0.802, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (396, 'base', 'NIC', 2022, 6730662, 32764782125, 5.53, 0.822, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (397, 'base', 'PAN', 1990, 2455588, 17035767000, 2.625, 1.069, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (398, 'base', 'PAN', 1991, 2508273, 18696766794, 3.096, 1.234, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (399, 'base', 'PAN', 1992, 2561342, 20281943424, 4.102, 1.601, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (400, 'base', 'PAN', 1993, 2615099, 21447805218, 3.757, 1.436, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (401, 'base', 'PAN', 1994, 2669545, 22126487628, 4.143, 1.552, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (402, 'base', 'PAN', 1995, 2724555, 22570156089, 3.616, 1.327, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (403, 'base', 'PAN', 1996, 2780228, 23274084902, 4.397, 1.581, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (404, 'base', 'PAN', 1997, 2836702, 24846156289, 4.572, 1.612, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (405, 'base', 'PAN', 1998, 2893918, 26740256885, 5.872, 2.029, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (406, 'base', 'PAN', 1999, 2951820, 27866809468, 5.589, 1.893, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (407, 'base', 'PAN', 2000, 3010376, 28706485449, 5.665, 1.882, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (408, 'base', 'PAN', 2001, 3069545, 28943056968, 6.935, 2.259, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (409, 'base', 'PAN', 2002, 3129343, 29668000666, 5.746, 1.836, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (410, 'base', 'PAN', 2003, 3189813, 31009621095, 5.947, 1.864, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (411, 'base', 'PAN', 2004, 3251158, 33428600750, 5.552, 1.708, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (412, 'base', 'PAN', 2005, 3313024, 35933065263, 6.793, 2.05, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (413, 'base', 'PAN', 2006, 3375024, 39099565107, 7.333, 2.173, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (414, 'base', 'PAN', 2007, 3437490, 43958183203, 7.218, 2.1, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (415, 'base', 'PAN', 2008, 3500646, 47885663330, 6.809, 1.945, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (416, 'base', 'PAN', 2009, 3564383, 48772972500, 8.051, 2.259, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (417, 'base', 'PAN', 2010, 3628537, 51741885375, 9.06, 2.497, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (418, 'base', 'PAN', 2011, 3693509, 57996520000, 9.899, 2.68, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (419, 'base', 'PAN', 2012, 3759261, 63359010000, 9.54, 2.538, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (420, 'base', 'PAN', 2013, 3825333, 67546261000, 10.274, 2.686, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (421, 'base', 'PAN', 2014, 3892100, 71636840000, 10.693, 2.747, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (422, 'base', 'PAN', 2015, 3960034, 75784011000, 10.652, 2.69, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (423, 'base', 'PAN', 2016, 4029085, 79454188125, 10.334, 2.565, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (424, 'base', 'PAN', 2017, 4098704, 83812229677, 8.384, 2.046, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (425, 'base', 'PAN', 2018, 4167860, 86820962356, 9.715, 2.331, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (426, 'base', 'PAN', 2019, 4234698, 89670319909, 12.19, 2.879, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (427, 'base', 'PAN', 2020, 4293258, 73827064971, 8.459, 1.97, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (428, 'base', 'PAN', 2021, 4345410, 85518149482, 10.438, 2.402, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (429, 'base', 'PAN', 2022, 4400775, 94762119668, 10.834, 2.462, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (430, 'base', 'PRY', 1990, 4035752, 22196120000, 2.137, 0.53, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (431, 'base', 'PRY', 1991, 4144370, 22815091205, 2.105, 0.508, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (432, 'base', 'PRY', 1992, 4253608, 23297733832, 2.578, 0.606, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (433, 'base', 'PRY', 1993, 4362706, 24342699255, 2.916, 0.668, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (434, 'base', 'PRY', 1994, 4471423, 25180861240, 3.401, 0.761, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (435, 'base', 'PRY', 1995, 4579803, 26637512671, 3.925, 0.857, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (436, 'base', 'PRY', 1996, 4687540, 26835505969, 3.706, 0.791, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (437, 'base', 'PRY', 1997, 4794415, 27717303684, 4.114, 0.858, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (438, 'base', 'PRY', 1998, 4900028, 27958225603, 4.407, 0.899, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (439, 'base', 'PRY', 1999, 5003139, 27635393000, 4.384, 0.876, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (440, 'base', 'PRY', 2000, 5100875, 26799187738, 3.611, 0.708, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (441, 'base', 'PRY', 2001, 5187690, 27438613750, 3.717, 0.716, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (442, 'base', 'PRY', 2002, 5261334, 31664872141, 3.879, 0.737, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (443, 'base', 'PRY', 2003, 5326437, 33135448282, 4.037, 0.758, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (444, 'base', 'PRY', 2004, 5388181, 34591080511, 4.069, 0.755, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (445, 'base', 'PRY', 2005, 5448100, 35443580706, 3.783, 0.694, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (446, 'base', 'PRY', 2006, 5505145, 37261533412, 4.04, 0.734, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (447, 'base', 'PRY', 2007, 5559385, 39406021841, 4.195, 0.755, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (448, 'base', 'PRY', 2008, 5613577, 42050621581, 4.368, 0.778, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (449, 'base', 'PRY', 2009, 5671243, 40509009629, 4.609, 0.813, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (450, 'base', 'PRY', 2010, 5737973, 45961696292, 5.102, 0.889, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (451, 'base', 'PRY', 2011, 5814632, 48113309093, 5.294, 0.91, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (452, 'base', 'PRY', 2012, 5897011, 47772664940, 5.236, 0.888, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (453, 'base', 'PRY', 2013, 5982447, 51734453611, 5.261, 0.879, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (454, 'base', 'PRY', 2014, 6069819, 54476893712, 5.55, 0.914, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (455, 'base', 'PRY', 2015, 6159106, 56087783311, 6.152, 0.999, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (456, 'base', 'PRY', 2016, 6249129, 58481604773, 7.307, 1.169, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (457, 'base', 'PRY', 2017, 6338658, 61294571103, 8.09, 1.276, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (458, 'base', 'PRY', 2018, 6427382, 63258456042, 8.665, 1.348, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (459, 'base', 'PRY', 2019, 6515059, 63004153609, 8.419, 1.292, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (460, 'base', 'PRY', 2020, 6603741, 62487519891, 7.972, 1.207, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (461, 'base', 'PRY', 2021, 6684184, 64997640183, 8.531, 1.276, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (462, 'base', 'PRY', 2022, 6760460, 65127634644, 7.904, 1.169, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (463, 'base', 'PER', 1990, 22014772, 103572000000, 21.434, 0.974, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (464, 'base', 'PER', 1991, 22483784, 108468600578, 20.798, 0.925, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (465, 'base', 'PER', 1992, 22946345, 110495351335, 21, 0.915, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (466, 'base', 'PER', 1993, 23413783, 92121419172, 23.892, 1.02, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (467, 'base', 'PER', 1994, 23881497, 103509723878, 24.188, 1.013, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (468, 'base', 'PER', 1995, 24348922, 111333590886, 25.378, 1.042, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (469, 'base', 'PER', 1996, 24811174, 114659592873, 24.838, 1.001, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (470, 'base', 'PER', 1997, 25274149, 122417899136, 27.89, 1.104, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (471, 'base', 'PER', 1998, 25738101, 122316689368, 28.238, 1.097, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (472, 'base', 'PER', 1999, 26186499, 124629013218, 29.716, 1.135, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (473, 'base', 'PER', 2000, 26598328, 128561599053, 28.806, 1.083, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (474, 'base', 'PER', 2001, 26964610, 130005019162, 25.41, 0.942, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (475, 'base', 'PER', 2002, 27288211, 137911092694, 25.774, 0.945, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (476, 'base', 'PER', 2003, 27580485, 144583674826, 25.087, 0.91, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (477, 'base', 'PER', 2004, 27852190, 152840586065, 28.727, 1.031, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (478, 'base', 'PER', 2005, 28101175, 163489485317, 30.504, 1.086, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (479, 'base', 'PER', 2006, 28324488, 176775277493, 28.527, 1.007, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (480, 'base', 'PER', 2007, 28530704, 192942634714, 34.688, 1.216, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (481, 'base', 'PER', 2008, 28719038, 211009673563, 35.84, 1.248, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (482, 'base', 'PER', 2009, 28896819, 212830474173, 39.723, 1.375, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (483, 'base', 'PER', 2010, 29086021, 230353256282, 42.851, 1.473, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (484, 'base', 'PER', 2011, 29304083, 244711917914, 42.405, 1.447, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (485, 'base', 'PER', 2012, 29550367, 259737230567, 45.783, 1.549, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (486, 'base', 'PER', 2013, 29817908, 274939626306, 43.218, 1.449, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (487, 'base', 'PER', 2014, 30115825, 281488723310, 49.837, 1.655, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (488, 'base', 'PER', 2015, 30457598, 290642734598, 49.5, 1.625, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (489, 'base', 'PER', 2016, 30866497, 302131843581, 52.841, 1.712, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (490, 'base', 'PER', 2017, 31324639, 309742529723, 54.972, 1.755, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (491, 'base', 'PER', 2018, 31897590, 322061010919, 56.314, 1.765, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (492, 'base', 'PER', 2019, 32449302, 329252610797, 58.59, 1.806, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (493, 'base', 'PER', 2020, 32838577, 292988745490, 45.806, 1.395, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (494, 'base', 'PER', 2021, 33155883, 332691638600, 56.706, 1.71, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (495, 'base', 'PER', 2022, 33475436, 341677633395, 61.583, 1.84, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (496, 'base', 'URY', 1990, 3104404, 32048550000, 4.035, 1.3, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (497, 'base', 'URY', 1991, 3122357, 33068762787, 4.599, 1.473, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (498, 'base', 'URY', 1992, 3139704, 35598179277, 5.206, 1.658, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (499, 'base', 'URY', 1993, 3156351, 36471137081, 4.487, 1.422, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (500, 'base', 'URY', 1994, 3172839, 39036401631, 4.07, 1.283, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (501, 'base', 'URY', 1995, 3189438, 38399568880, 4.609, 1.445, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (502, 'base', 'URY', 1996, 3206329, 40381614675, 5.465, 1.704, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (503, 'base', 'URY', 1997, 3223349, 42411759380, 5.567, 1.727, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (504, 'base', 'URY', 1998, 3239286, 44280079225, 5.702, 1.76, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (505, 'base', 'URY', 1999, 3254020, 43167608203, 6.748, 2.074, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (506, 'base', 'URY', 2000, 3266212, 42357504785, 5.303, 1.623, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (507, 'base', 'URY', 2001, 3274257, 40598224745, 5.088, 1.554, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (508, 'base', 'URY', 2002, 3278868, 37250866884, 4.598, 1.402, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (509, 'base', 'URY', 2003, 3281188, 37483201754, 4.574, 1.394, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (510, 'base', 'URY', 2004, 3283157, 39270203111, 5.622, 1.712, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (511, 'base', 'URY', 2005, 3285776, 41988118660, 5.803, 1.766, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (512, 'base', 'URY', 2006, 3289508, 43608062782, 6.67, 2.028, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (513, 'base', 'URY', 2007, 3295155, 46197426762, 6.015, 1.825, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (514, 'base', 'URY', 2008, 3302184, 49265998696, 8.265, 2.503, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (515, 'base', 'URY', 2009, 3310093, 50291695148, 8.045, 2.431, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (516, 'base', 'URY', 2010, 3318581, 54642867455, 6.402, 1.929, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (517, 'base', 'URY', 2011, 3326829, 57427770581, 7.745, 2.328, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (518, 'base', 'URY', 2012, 3335406, 59459565927, 8.634, 2.589, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (519, 'base', 'URY', 2013, 3345335, 62217298965, 7.531, 2.251, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (520, 'base', 'URY', 2014, 3356343, 64232518554, 6.735, 2.007, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (521, 'base', 'URY', 2015, 3368022, 64470831197, 6.786, 2.015, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (522, 'base', 'URY', 2016, 3379279, 65560386931, 6.568, 1.944, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (523, 'base', 'URY', 2017, 3388444, 66627711123, 6.199, 1.829, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (524, 'base', 'URY', 2018, 3394538, 66946183643, 6.618, 1.95, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (525, 'base', 'URY', 2019, 3397206, 67180494669, 6.456, 1.9, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (526, 'base', 'URY', 2020, 3398966, 63072414563, 6.524, 1.919, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (527, 'base', 'URY', 2021, 3396693, 65848852721, 7.888, 2.322, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (528, 'base', 'URY', 2022, 3390913, 69066228178, 7.563, 2.23, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (529, 'base', 'VEN', 1990, 19827005, 256078525417, 121.707, 6.138, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (530, 'base', 'VEN', 1991, 20304898, 282132286314, 115.1, 5.669, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (531, 'base', 'VEN', 1992, 20780946, 301055402293, 105.468, 5.075, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (532, 'base', 'VEN', 1993, 21254525, 303263920492, 123.704, 5.82, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (533, 'base', 'VEN', 1994, 21725186, 297728620446, 119.68, 5.509, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (534, 'base', 'VEN', 1995, 22193822, 310657285215, 125.611, 5.66, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (535, 'base', 'VEN', 1996, 22662117, 311633007305, 118.783, 5.241, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (536, 'base', 'VEN', 1997, 23131691, 332907949755, 133.679, 5.779, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (537, 'base', 'VEN', 1998, 23601341, 335631906948, 138.679, 5.876, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (538, 'base', 'VEN', 1999, 24066595, 316971287567, 142.214, 5.909, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (539, 'base', 'VEN', 2000, 24526707, 330236189305, 141.704, 5.778, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (540, 'base', 'VEN', 2001, 24979934, 343312598582, 129.343, 5.178, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (541, 'base', 'VEN', 2002, 25435674, 314003719638, 163.163, 6.415, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (542, 'base', 'VEN', 2003, 25892710, 291333920302, 153.224, 5.918, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (543, 'base', 'VEN', 2004, 26340843, 346317458927, 141.039, 5.354, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (544, 'base', 'VEN', 2005, 26785797, 383570387195, 146.69, 5.476, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (545, 'base', 'VEN', 2006, 27224691, 423878563812, 153.581, 5.641, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (546, 'base', 'VEN', 2007, 27649369, 462276737389, 151.98, 5.497, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (547, 'base', 'VEN', 2008, 28053694, 488287068325, 153.355, 5.466, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (548, 'base', 'VEN', 2009, 28438296, 474358611901, 149.67, 5.263, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (549, 'base', 'VEN', 2010, 28813101, 477591738082, 187.218, 6.498, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (550, 'base', 'VEN', 2011, 29185220, 502688619769, 172.012, 5.894, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (551, 'base', 'VEN', 2012, 29553829, 530969916373, 183.885, 6.222, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (552, 'base', 'VEN', 2013, 29912195, 538100828642, 213.728, 7.145, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (553, 'base', 'VEN', 2014, 30254080, 517147151484, 193.21, 6.386, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (554, 'base', 'VEN', 2015, 30573968, 484975458402, 180.951, 5.918, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (555, 'base', 'VEN', 2016, 30765719, 402335647692, 162.431, 5.28, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (556, 'base', 'VEN', 2017, 30565331, 339285602968, 148.918, 4.872, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (557, 'base', 'VEN', 2018, 29807591, 272599019803, 118.826, 3.986, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (558, 'base', 'VEN', 2019, 28938096, 197170883456, 123.118, 4.255, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (559, 'base', 'VEN', 2020, 28444080, 138029481377, 93.44, 3.285, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (560, 'base', 'VEN', 2021, 28237830, 138656126606, 103.557, 3.667, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (561, 'base', 'VEN', 2022, 28213015, 149682062815, 108.39, 3.842, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (562, 'alteracion', 'ARG', 1990, 32755907, 338751144000, 112.786, 3.443, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (563, 'alteracion', 'ARG', 1991, 33230293, 376057930424, 118.606, 3.569, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (564, 'alteracion', 'ARG', 1992, 33693532, 416679827242, 122.023, 3.622, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (565, 'alteracion', 'ARG', 1993, 34152719, 444780261628, 119.575, 3.501, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (566, 'alteracion', 'ARG', 1994, 34613492, 472926751991, 119.752, 3.46, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (567, 'alteracion', 'ARG', 1995, 35070016, 461601030169, 126.764, 3.615, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (568, 'alteracion', 'ARG', 1996, 35513795, 489406483416, 133.164, 3.75, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (569, 'alteracion', 'ARG', 1997, 35947790, 531526379817, 138.365, 3.849, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (570, 'alteracion', 'ARG', 1998, 36372862, 554567078807, 141.301, 3.885, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (571, 'alteracion', 'ARG', 1999, 36794687, 538270560194, 150.232, 4.083, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (572, 'alteracion', 'ARG', 2000, 37213986, 536480965694, 145.905, 3.921, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (573, 'alteracion', 'ARG', 2001, 37624817, 514867255248, 134.015, 3.562, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (574, 'alteracion', 'ARG', 2002, 38029345, 460558541367, 123.728, 3.253, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (575, 'alteracion', 'ARG', 2003, 38424283, 503104157615, 133.571, 3.476, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (576, 'alteracion', 'ARG', 2004, 38815915, 550306327169, 156.294, 4.027, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (577, 'alteracion', 'ARG', 2005, 39216786, 601050418142, 160.684, 4.097, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (578, 'alteracion', 'ARG', 2006, 39622113, 652296814311, 172.704, 4.359, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (579, 'alteracion', 'ARG', 2007, 40016767, 714725198062, 172.291, 4.305, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (580, 'alteracion', 'ARG', 2008, 40424151, 747157417513, 186.778, 4.62, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (581, 'alteracion', 'ARG', 2009, 40854832, 705920838368, 177.781, 4.352, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (582, 'alteracion', 'ARG', 2010, 41288694, 785785170150, 185.707, 4.498, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (583, 'alteracion', 'ARG', 2011, 41730655, 837742673804, 188.263, 4.511, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (584, 'alteracion', 'ARG', 2012, 42161718, 829147409948, 189.39, 4.492, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (585, 'alteracion', 'ARG', 2013, 42582453, 849088398588, 188.474, 4.426, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (586, 'alteracion', 'ARG', 2014, 43024071, 827750786191, 187.515, 4.358, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (587, 'alteracion', 'ARG', 2015, 43477011, 850356641236, 190.77, 4.388, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (588, 'alteracion', 'ARG', 2016, 43900312, 832669278245, 188.978, 4.305, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (589, 'alteracion', 'ARG', 2017, 44288898, 856142153676, 185.992, 4.2, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (590, 'alteracion', 'ARG', 2018, 44654876, 833736983405, 180.665, 4.046, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (591, 'alteracion', 'ARG', 2019, 44973469, 817053926667, 178.894, 3.978, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (592, 'alteracion', 'ARG', 2020, 45191960, 735814250460, 162.88, 3.604, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (593, 'alteracion', 'ARG', 2021, 45312282, 812324184006, 188.674, 4.164, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (594, 'alteracion', 'ARG', 2022, 45407904, 854914363923, 186.453, 4.106, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (595, 'alteracion', 'BOL', 1990, 7130143, 23021797458, 10.047, 1.409, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (596, 'alteracion', 'BOL', 1991, 7280294, 24300991136, 10.531, 1.447, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (597, 'alteracion', 'BOL', 1992, 7430337, 24762215565, 11.054, 1.488, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (598, 'alteracion', 'BOL', 1993, 7579196, 25872205207, 11.573, 1.527, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (599, 'alteracion', 'BOL', 1994, 7727320, 27129137815, 9.668, 1.251, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (600, 'alteracion', 'BOL', 1995, 7874676, 28456929800, 9.052, 1.15, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (601, 'alteracion', 'BOL', 1996, 8021742, 29770158709, 10.053, 1.253, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (602, 'alteracion', 'BOL', 1997, 8167911, 31321344983, 11.766, 1.441, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (603, 'alteracion', 'BOL', 1998, 8313400, 32973947605, 11.286, 1.358, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (604, 'alteracion', 'BOL', 1999, 8459810, 33199090219, 10.98, 1.298, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (605, 'alteracion', 'BOL', 2000, 8606330, 34126236477, 8.486, 0.986, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (606, 'alteracion', 'BOL', 2001, 8752740, 34794954024, 8.8, 1.005, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (607, 'alteracion', 'BOL', 2002, 8900358, 35770128530, 10.463, 1.176, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (608, 'alteracion', 'BOL', 2003, 9050703, 36849589696, 11.034, 1.219, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (609, 'alteracion', 'BOL', 2004, 9204297, 38518211935, 11.106, 1.207, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (610, 'alteracion', 'BOL', 2005, 9360758, 40366066215, 12.366, 1.321, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (611, 'alteracion', 'BOL', 2006, 9521685, 42467223163, 12.453, 1.308, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (612, 'alteracion', 'BOL', 2007, 9685960, 44577390720, 12.81, 1.322, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (613, 'alteracion', 'BOL', 2008, 9850859, 47500614555, 13.075, 1.327, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (614, 'alteracion', 'BOL', 2009, 10016279, 49290119749, 13.692, 1.367, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (615, 'alteracion', 'BOL', 2010, 10182345, 51541502268, 14.871, 1.46, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (616, 'alteracion', 'BOL', 2011, 10348931, 54437027542, 16.085, 1.554, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (617, 'alteracion', 'BOL', 2012, 10515814, 57225289193, 17.576, 1.671, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (618, 'alteracion', 'BOL', 2013, 10682612, 61114326124, 17.819, 1.668, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (619, 'alteracion', 'BOL', 2014, 10848889, 64451770571, 19.926, 1.837, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (620, 'alteracion', 'BOL', 2015, 11014707, 67582198248, 19.919, 1.808, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (621, 'alteracion', 'BOL', 2016, 11180020, 70463901130, 21.374, 1.912, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (622, 'alteracion', 'BOL', 2017, 11344591, 73419862854, 22.263, 1.962, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (623, 'alteracion', 'BOL', 2018, 11508370, 76521114837, 22.609, 1.965, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (624, 'alteracion', 'BOL', 2019, 11671386, 78217588630, 22.668, 1.942, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (625, 'alteracion', 'BOL', 2020, 11816301, 71382934039, 18.341, 1.552, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (626, 'alteracion', 'BOL', 2021, 11937369, 75741579784, 21.778, 1.824, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (627, 'alteracion', 'BOL', 2022, 12077156, 78165311428, 23.416, 1.939, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (628, 'alteracion', 'BRA', 1990, 149143223, 1185475140000, 218.658, 1.466, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (629, 'alteracion', 'BRA', 1991, 151724253, 1213090136106, 229.394, 1.512, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (630, 'alteracion', 'BRA', 1992, 154275077, 1221828516629, 233.601, 1.514, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (631, 'alteracion', 'BRA', 1993, 156794574, 1298220757545, 244.306, 1.558, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (632, 'alteracion', 'BRA', 1994, 159265011, 1391783970549, 254.002, 1.595, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (633, 'alteracion', 'BRA', 1995, 161735079, 1468835128486, 268.678, 1.661, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (634, 'alteracion', 'BRA', 1996, 164202549, 1520364859776, 289.311, 1.762, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (635, 'alteracion', 'BRA', 1997, 166661662, 1591956040321, 306.949, 1.842, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (636, 'alteracion', 'BRA', 1998, 169159651, 1617675773756, 317.359, 1.876, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (637, 'alteracion', 'BRA', 1999, 171641544, 1645887982219, 327.256, 1.907, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (638, 'alteracion', 'BRA', 2000, 174018278, 1739728033832, 340.183, 1.955, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (639, 'alteracion', 'BRA', 2001, 176301201, 1785513006345, 346.166, 1.963, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (640, 'alteracion', 'BRA', 2002, 178503485, 1861742323845, 347.765, 1.948, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (641, 'alteracion', 'BRA', 2003, 180622688, 1904932706436, 344.645, 1.908, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (642, 'alteracion', 'BRA', 2004, 182675144, 2038447931287, 361.434, 1.979, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (643, 'alteracion', 'BRA', 2005, 184688101, 2129214530430, 364.371, 1.973, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (644, 'alteracion', 'BRA', 2006, 186653099, 2240805319046, 368.871, 1.976, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (645, 'alteracion', 'BRA', 2007, 188552311, 2405626901513, 390.573, 2.071, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (646, 'alteracion', 'BRA', 2008, 190367297, 2559842659987, 412.638, 2.168, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (647, 'alteracion', 'BRA', 2009, 192079958, 2589568436235, 389.775, 2.029, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (648, 'alteracion', 'BRA', 2010, 193701931, 2820492538862, 440.269, 2.273, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (649, 'alteracion', 'BRA', 2011, 195284736, 2968455007203, 461.911, 2.365, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (650, 'alteracion', 'BRA', 2012, 196876113, 3025484250011, 497.468, 2.527, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (651, 'alteracion', 'BRA', 2013, 198478290, 3116394665745, 531.569, 2.678, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (652, 'alteracion', 'BRA', 2014, 200085126, 3132099937531, 556.526, 2.781, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (653, 'alteracion', 'BRA', 2015, 201675534, 3021043246476, 528.174, 2.619, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (654, 'alteracion', 'BRA', 2016, 203218108, 2922076150345, 491.745, 2.42, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (655, 'alteracion', 'BRA', 2017, 204703440, 2960731613785, 497.152, 2.429, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (656, 'alteracion', 'BRA', 2018, 206107265, 3917603412111, 476.437, 2.312, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (657, 'alteracion', 'BRA', 2019, 207455459, 3965425307431, 476.73, 2.298, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (658, 'alteracion', 'BRA', 2020, 208660845, 3835490686643, 445.645, 2.136, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (659, 'alteracion', 'BRA', 2021, 209550291, 4026834779558, 496.151, 2.368, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (660, 'alteracion', 'BRA', 2022, 210306411, 4143636780092, 480.648, 2.285, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (661, 'alteracion', 'CHL', 1990, 13437181, 133955187000, 33.095, 2.463, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (662, 'alteracion', 'CHL', 1991, 13662482, 143694660776, 31.207, 2.284, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (663, 'alteracion', 'CHL', 1992, 13884579, 160277244361, 32.305, 2.327, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (664, 'alteracion', 'CHL', 1993, 14102276, 170385338997, 34.321, 2.434, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (665, 'alteracion', 'CHL', 1994, 14316263, 178942754051, 38.404, 2.683, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (666, 'alteracion', 'CHL', 1995, 14527382, 196694148759, 41.834, 2.88, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (667, 'alteracion', 'CHL', 1996, 14734049, 209865805164, 48.648, 3.302, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (668, 'alteracion', 'CHL', 1997, 14932436, 222279419403, 56.305, 3.771, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (669, 'alteracion', 'CHL', 1998, 15127799, 227977542773, 57.738, 3.817, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (670, 'alteracion', 'CHL', 1999, 15319311, 224771940848, 61.811, 4.035, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (671, 'alteracion', 'CHL', 2000, 15503638, 233340518904, 58.591, 3.779, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (672, 'alteracion', 'CHL', 2001, 15683852, 239642803054, 53.014, 3.38, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (673, 'alteracion', 'CHL', 2002, 15857926, 243288829547, 54.971, 3.466, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (674, 'alteracion', 'CHL', 2003, 16024755, 250723122339, 55.533, 3.465, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (675, 'alteracion', 'CHL', 2004, 16187324, 264146071325, 59.653, 3.685, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (676, 'alteracion', 'CHL', 2005, 16348780, 278000705012, 61.296, 3.749, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (677, 'alteracion', 'CHL', 2006, 16509195, 293258343549, 64.209, 3.889, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (678, 'alteracion', 'CHL', 2007, 16671571, 305709457316, 70.634, 4.237, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (679, 'alteracion', 'CHL', 2008, 16838987, 314032357531, 70.696, 4.198, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (680, 'alteracion', 'CHL', 2009, 17009730, 306660166266, 65.861, 3.872, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (681, 'alteracion', 'CHL', 2010, 17181463, 321457401232, 71.465, 4.159, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (682, 'alteracion', 'CHL', 2011, 17351810, 338708860136, 78.35, 4.515, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (683, 'alteracion', 'CHL', 2012, 17519116, 359556383692, 79.588, 4.543, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (684, 'alteracion', 'CHL', 2013, 17687006, 371454072393, 81.596, 4.613, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (685, 'alteracion', 'CHL', 2014, 17864192, 378114271615, 77.773, 4.354, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (686, 'alteracion', 'CHL', 2015, 18047630, 386251266445, 81.812, 4.533, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (687, 'alteracion', 'CHL', 2016, 18267225, 393022253885, 84.509, 4.626, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (688, 'alteracion', 'CHL', 2017, 18558868, 398359518680, 84.453, 4.551, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (689, 'alteracion', 'CHL', 2018, 18893185, 414254051745, 84.689, 4.483, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (690, 'alteracion', 'CHL', 2019, 19197748, 417331966568, 92.013, 4.793, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (691, 'alteracion', 'CHL', 2020, 19370621, 391686945225, 80.612, 4.162, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (692, 'alteracion', 'CHL', 2021, 19456323, 437659188270, 83.992, 4.317, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (693, 'alteracion', 'CHL', 2022, 19553033, 448338105532, 82.676, 4.228, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (694, 'alteracion', 'COL', 1990, 32440064, 253538201000, 56.062, 1.728, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (695, 'alteracion', 'COL', 1991, 33098373, 259415683485, 55.862, 1.688, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (696, 'alteracion', 'COL', 1992, 33760571, 270562880339, 60.461, 1.791, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (697, 'alteracion', 'COL', 1993, 34441479, 286025318326, 62.374, 1.811, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (698, 'alteracion', 'COL', 1994, 35127408, 300636179033, 65.772, 1.872, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (699, 'alteracion', 'COL', 1995, 35804670, 316101744239, 62.131, 1.735, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (700, 'alteracion', 'COL', 1996, 36462740, 322403822039, 62.387, 1.711, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (701, 'alteracion', 'COL', 1997, 37121155, 333997136300, 67.968, 1.831, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (702, 'alteracion', 'COL', 1998, 37792169, 335365604121, 68.359, 1.809, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (703, 'alteracion', 'COL', 1999, 38454861, 321583145089, 57.975, 1.508, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (704, 'alteracion', 'COL', 2000, 39089939, 330615619673, 58.939, 1.508, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (705, 'alteracion', 'COL', 2001, 39709263, 336096684249, 59.191, 1.491, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (706, 'alteracion', 'COL', 2002, 40324684, 344517683680, 58.036, 1.439, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (707, 'alteracion', 'COL', 2003, 40937426, 357889195415, 59.588, 1.456, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (708, 'alteracion', 'COL', 2004, 41543177, 376728225954, 56.9, 1.37, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (709, 'alteracion', 'COL', 2005, 42128978, 394076061209, 62.66, 1.487, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (710, 'alteracion', 'COL', 2006, 42691081, 420283862175, 65.071, 1.524, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (711, 'alteracion', 'COL', 2007, 43235374, 448731322364, 62.059, 1.435, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (712, 'alteracion', 'COL', 2008, 43758805, 464038717488, 69.008, 1.577, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (713, 'alteracion', 'COL', 2009, 44271543, 471326580093, 73.907, 1.669, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (714, 'alteracion', 'COL', 2010, 44777325, 489870174161, 77.516, 1.731, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (715, 'alteracion', 'COL', 2011, 45259614, 521323240921, 77.496, 1.712, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (716, 'alteracion', 'COL', 2012, 45715807, 541722649583, 80.583, 1.763, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (717, 'alteracion', 'COL', 2013, 46151583, 569534665242, 87.525, 1.896, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (718, 'alteracion', 'COL', 2014, 46565426, 595158021031, 94.171, 2.022, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (719, 'alteracion', 'COL', 2015, 46969938, 612750891790, 92.911, 1.978, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (720, 'alteracion', 'COL', 2016, 47437513, 625545111723, 94.734, 1.997, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (721, 'alteracion', 'COL', 2017, 48131076, 634046295892, 74.44, 1.547, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (722, 'alteracion', 'COL', 2018, 49024463, 650303209362, 89.217, 1.82, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (723, 'alteracion', 'COL', 2019, 49907987, 671028388046, 101.932, 2.042, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (724, 'alteracion', 'COL', 2020, 50629997, 622365414246, 93.629, 1.849, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (725, 'alteracion', 'COL', 2021, 51188174, 690925195330, 103.415, 2.02, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (726, 'alteracion', 'COL', 2022, 51737944, 742716953392, 101.544, 1.963, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (727, 'alteracion', 'CRI', 1990, 3121707, 22906633594, 3.019, 0.967, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (728, 'alteracion', 'CRI', 1991, 3202182, 23392535070, 3.315, 1.035, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (729, 'alteracion', 'CRI', 1992, 3284261, 25455642664, 3.762, 1.146, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (730, 'alteracion', 'CRI', 1993, 3367436, 27068748885, 3.885, 1.154, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (731, 'alteracion', 'CRI', 1994, 3451122, 28250615652, 5.191, 1.504, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (732, 'alteracion', 'CRI', 1995, 3535179, 29404437442, 4.793, 1.356, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (733, 'alteracion', 'CRI', 1996, 3619012, 29695504987, 4.698, 1.298, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (734, 'alteracion', 'CRI', 1997, 3701713, 31327517132, 4.905, 1.325, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (735, 'alteracion', 'CRI', 1998, 3782840, 33453800269, 5.162, 1.365, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (736, 'alteracion', 'CRI', 1999, 3862103, 34758013094, 5.365, 1.389, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (737, 'alteracion', 'CRI', 2000, 3937737, 36043077867, 5.429, 1.379, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (738, 'alteracion', 'CRI', 2001, 4008951, 37338984417, 5.689, 1.419, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (739, 'alteracion', 'CRI', 2002, 4075710, 38566391693, 6.324, 1.552, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (740, 'alteracion', 'CRI', 2003, 4138791, 40104618605, 6.643, 1.605, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (741, 'alteracion', 'CRI', 2004, 4200079, 41810218746, 6.7, 1.595, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (742, 'alteracion', 'CRI', 2005, 4261240, 43414436973, 6.4, 1.502, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (743, 'alteracion', 'CRI', 2006, 4321337, 46549505108, 7.041, 1.629, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (744, 'alteracion', 'CRI', 2007, 4380250, 50253055044, 7.674, 1.752, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (745, 'alteracion', 'CRI', 2008, 4440058, 52514579539, 7.767, 1.749, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (746, 'alteracion', 'CRI', 2009, 4499788, 51990443852, 7.547, 1.677, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (747, 'alteracion', 'CRI', 2010, 4555965, 54669051273, 7.577, 1.663, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (748, 'alteracion', 'CRI', 2011, 4609834, 56719502938, 7.374, 1.6, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (749, 'alteracion', 'CRI', 2012, 4663930, 59489116143, 7.348, 1.576, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (750, 'alteracion', 'CRI', 2013, 4716153, 60973369897, 7.726, 1.638, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (751, 'alteracion', 'CRI', 2014, 4767126, 63133053443, 7.827, 1.642, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (752, 'alteracion', 'CRI', 2015, 4818045, 65438671759, 7.457, 1.548, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (753, 'alteracion', 'CRI', 2016, 4867003, 68189707920, 8.068, 1.658, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (754, 'alteracion', 'CRI', 2017, 4913177, 71025038908, 8.219, 1.673, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (755, 'alteracion', 'CRI', 2018, 4957813, 72883048113, 8.19, 1.652, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (756, 'alteracion', 'CRI', 2019, 4999549, 74645366733, 7.841, 1.568, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (757, 'alteracion', 'CRI', 2020, 5034323, 71455765338, 7.059, 1.402, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (758, 'alteracion', 'CRI', 2021, 5059991, 77015741091, 8.037, 1.588, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (759, 'alteracion', 'CRI', 2022, 5081764, 80345898158, 8.346, 1.642, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (760, 'alteracion', 'ECU', 1990, 10473674, 64188502782, 18.3, 1.747, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (761, 'alteracion', 'ECU', 1991, 10702377, 67933582437, 18.386, 1.718, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (762, 'alteracion', 'ECU', 1992, 10930128, 70873835048, 19.414, 1.776, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (763, 'alteracion', 'ECU', 1993, 11154283, 72804333284, 18.021, 1.616, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (764, 'alteracion', 'ECU', 1994, 11372197, 76428090430, 14.562, 1.28, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (765, 'alteracion', 'ECU', 1995, 11590519, 78692037555, 22.042, 1.902, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (766, 'alteracion', 'ECU', 1996, 11810954, 80612101466, 25.139, 2.128, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (767, 'alteracion', 'ECU', 1997, 12031129, 84682917021, 21.707, 1.804, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (768, 'alteracion', 'ECU', 1998, 12251188, 88055994335, 23.264, 1.899, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (769, 'alteracion', 'ECU', 1999, 12470800, 84464765477, 22.195, 1.78, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (770, 'alteracion', 'ECU', 2000, 12689215, 85978888021, 21.191, 1.67, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (771, 'alteracion', 'ECU', 2001, 12910736, 90060703680, 23.732, 1.838, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (772, 'alteracion', 'ECU', 2002, 13138473, 94404507340, 25.312, 1.927, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (773, 'alteracion', 'ECU', 2003, 13372304, 97642542688, 27.692, 2.071, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (774, 'alteracion', 'ECU', 2004, 13608700, 106393261231, 30.354, 2.23, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (775, 'alteracion', 'ECU', 2005, 13846162, 112798230080, 31.788, 2.296, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (776, 'alteracion', 'ECU', 2006, 14086138, 118581678982, 31.002, 2.201, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (777, 'alteracion', 'ECU', 2007, 14328783, 122016284055, 35.18, 2.455, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (778, 'alteracion', 'ECU', 2008, 14575201, 130654762337, 31.253, 2.144, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (779, 'alteracion', 'ECU', 2009, 14825960, 132310294703, 34.507, 2.327, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (780, 'alteracion', 'ECU', 2010, 15076697, 137913290159, 37.308, 2.475, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (781, 'alteracion', 'ECU', 2011, 15326232, 149795272280, 37.358, 2.438, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (782, 'alteracion', 'ECU', 2012, 15572195, 158246726051, 35.875, 2.304, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (783, 'alteracion', 'ECU', 2013, 15807132, 166075183974, 38.24, 2.419, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (784, 'alteracion', 'ECU', 2014, 16035127, 172367775440, 42.258, 2.635, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (785, 'alteracion', 'ECU', 2015, 16266229, 172538423301, 40.116, 2.466, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (786, 'alteracion', 'ECU', 2016, 16505142, 170423090933, 38.291, 2.32, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (787, 'alteracion', 'ECU', 2017, 16759515, 174458721084, 38.247, 2.282, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (788, 'alteracion', 'ECU', 2018, 17049542, 176707497535, 37.808, 2.218, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (789, 'alteracion', 'ECU', 2019, 17340017, 176728682555, 39.532, 2.28, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (790, 'alteracion', 'ECU', 2020, 17546058, 162965075602, 31.521, 1.796, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (791, 'alteracion', 'ECU', 2021, 17682454, 169866634253, 37.422, 2.116, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (792, 'alteracion', 'ECU', 2022, 17823900, 175028884708, 40.377, 2.265, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (793, 'alteracion', 'SLV', 1990, 5399728, 17260964768, 2.522, 0.467, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (794, 'alteracion', 'SLV', 1991, 5495081, 18153449125, 3.201, 0.582, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (795, 'alteracion', 'SLV', 1992, 5585611, 19825256603, 3.357, 0.601, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (796, 'alteracion', 'SLV', 1993, 5659959, 21604952339, 4.014, 0.709, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (797, 'alteracion', 'SLV', 1994, 5714138, 23258530978, 4.531, 0.793, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (798, 'alteracion', 'SLV', 1995, 5762135, 25119269330, 5.019, 0.871, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (799, 'alteracion', 'SLV', 1996, 5805286, 25931149474, 4.447, 0.766, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (800, 'alteracion', 'SLV', 1997, 5844578, 27444887250, 5.431, 0.929, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (801, 'alteracion', 'SLV', 1998, 5880786, 28907125564, 5.744, 0.977, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (802, 'alteracion', 'SLV', 1999, 5913908, 30355223155, 5.6, 0.947, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (803, 'alteracion', 'SLV', 2000, 5943363, 31478454275, 5.677, 0.955, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (804, 'alteracion', 'SLV', 2001, 5968058, 32499941192, 5.859, 0.982, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (805, 'alteracion', 'SLV', 2002, 5986629, 33751219265, 6.065, 1.013, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (806, 'alteracion', 'SLV', 2003, 5998597, 35029541311, 6.422, 1.071, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (807, 'alteracion', 'SLV', 2004, 6004673, 36185189370, 6.238, 1.039, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (808, 'alteracion', 'SLV', 2005, 6005583, 38001442916, 6.287, 1.047, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (809, 'alteracion', 'SLV', 2006, 6002321, 40054319005, 6.711, 1.118, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (810, 'alteracion', 'SLV', 2007, 6009820, 42202462933, 6.845, 1.139, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (811, 'alteracion', 'SLV', 2008, 6029302, 43393063628, 6.407, 1.063, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (812, 'alteracion', 'SLV', 2009, 6048284, 42668179532, 6.305, 1.042, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (813, 'alteracion', 'SLV', 2010, 6068253, 43862777197, 6.301, 1.038, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (814, 'alteracion', 'SLV', 2011, 6090128, 45520507146, 6.492, 1.066, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (815, 'alteracion', 'SLV', 2012, 6113977, 46608113564, 6.484, 1.061, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (816, 'alteracion', 'SLV', 2013, 6138845, 48017379514, 6.076, 0.99, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (817, 'alteracion', 'SLV', 2014, 6162952, 49026874064, 6.146, 0.997, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (818, 'alteracion', 'SLV', 2015, 6183675, 50319726389, 6.663, 1.077, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (819, 'alteracion', 'SLV', 2016, 6200808, 51794877474, 6.59, 1.063, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (820, 'alteracion', 'SLV', 2017, 6213538, 53295513328, 5.96, 0.959, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (821, 'alteracion', 'SLV', 2018, 6219803, 55053057931, 6.467, 1.04, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (822, 'alteracion', 'SLV', 2019, 6222316, 56393644127, 7.656, 1.23, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (823, 'alteracion', 'SLV', 2020, 6234679, 51960808936, 6.192, 0.993, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (824, 'alteracion', 'SLV', 2021, 6255780, 57771997522, 7.088, 1.133, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (825, 'alteracion', 'SLV', 2022, 6280316, 59270934820, 8.016, 1.276, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (826, 'alteracion', 'GTM', 1990, 9024775, 46309390000, 4.716, 0.523, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (827, 'alteracion', 'GTM', 1991, 9272592, 47626497282, 4.815, 0.519, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (828, 'alteracion', 'GTM', 1992, 9522265, 50269786731, 5.846, 0.614, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (829, 'alteracion', 'GTM', 1993, 9779760, 52486732016, 5.619, 0.575, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (830, 'alteracion', 'GTM', 1994, 10043713, 54315587488, 6.683, 0.665, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (831, 'alteracion', 'GTM', 1995, 10312999, 56765526295, 7.132, 0.692, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (832, 'alteracion', 'GTM', 1996, 10583528, 58480373177, 6.554, 0.619, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (833, 'alteracion', 'GTM', 1997, 10857754, 61054671663, 7.475, 0.688, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (834, 'alteracion', 'GTM', 1998, 11139147, 64142605771, 8.646, 0.776, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (835, 'alteracion', 'GTM', 1999, 11422977, 66910781466, 8.984, 0.786, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (836, 'alteracion', 'GTM', 2000, 11697592, 68731616093, 9.771, 0.835, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (837, 'alteracion', 'GTM', 2001, 11969423, 70402333033, 10.191, 0.851, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (838, 'alteracion', 'GTM', 2002, 12246923, 73303957428, 10.723, 0.876, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (839, 'alteracion', 'GTM', 2003, 12525843, 75388396403, 10.474, 0.836, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (840, 'alteracion', 'GTM', 2004, 12807409, 78142886190, 11.104, 0.867, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (841, 'alteracion', 'GTM', 2005, 13087637, 80920955084, 12.046, 0.92, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (842, 'alteracion', 'GTM', 2006, 13367455, 85238080655, 12.187, 0.912, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (843, 'alteracion', 'GTM', 2007, 13652042, 90511916055, 12.117, 0.888, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (844, 'alteracion', 'GTM', 2008, 13935172, 93386251977, 10.735, 0.77, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (845, 'alteracion', 'GTM', 2009, 14215614, 93773785204, 11.725, 0.825, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (846, 'alteracion', 'GTM', 2010, 14500118, 96390296358, 10.817, 0.746, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (847, 'alteracion', 'GTM', 2011, 14792123, 100335200000, 10.979, 0.742, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (848, 'alteracion', 'GTM', 2012, 15089639, 103492749162, 11.332, 0.751, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (849, 'alteracion', 'GTM', 2013, 15387339, 107099471666, 12.472, 0.811, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (850, 'alteracion', 'GTM', 2014, 15681725, 111858970345, 13.393, 0.854, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (851, 'alteracion', 'GTM', 2015, 15971745, 116436247567, 15.405, 0.965, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (852, 'alteracion', 'GTM', 2016, 16268761, 119554400888, 16.477, 1.013, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (853, 'alteracion', 'GTM', 2017, 16567363, 123236680953, 16.943, 1.023, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (854, 'alteracion', 'GTM', 2018, 16845688, 127435350812, 18.278, 1.085, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (855, 'alteracion', 'GTM', 2019, 17103803, 132535316516, 19.228, 1.124, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (856, 'alteracion', 'GTM', 2020, 17357331, 130197392340, 17.126, 0.987, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (857, 'alteracion', 'GTM', 2021, 17598652, 140588440273, 19.957, 1.134, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (858, 'alteracion', 'GTM', 2022, 17847877, 146224632616, 18.788, 1.053, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (859, 'alteracion', 'HND', 1990, 4980493, 14201085625, 2.503, 0.503, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (860, 'alteracion', 'HND', 1991, 5123797, 14777670050, 2.508, 0.49, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (861, 'alteracion', 'HND', 1992, 5271437, 15733343099, 2.831, 0.537, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (862, 'alteracion', 'HND', 1993, 5423253, 16847892598, 3.009, 0.555, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (863, 'alteracion', 'HND', 1994, 5579247, 16756478908, 3.372, 0.604, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (864, 'alteracion', 'HND', 1995, 5739636, 17579243982, 3.935, 0.686, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (865, 'alteracion', 'HND', 1996, 5903962, 18358896091, 3.866, 0.655, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (866, 'alteracion', 'HND', 1997, 6071458, 19427979548, 4.015, 0.661, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (867, 'alteracion', 'HND', 1998, 6234436, 20150664632, 4.86, 0.78, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (868, 'alteracion', 'HND', 1999, 6400470, 19928432930, 4.797, 0.749, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (869, 'alteracion', 'HND', 2000, 6577781, 21239307387, 5.025, 0.764, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (870, 'alteracion', 'HND', 2001, 6757992, 21992955509, 5.671, 0.839, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (871, 'alteracion', 'HND', 2002, 6938866, 22983633152, 5.935, 0.855, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (872, 'alteracion', 'HND', 2003, 7119213, 24205428089, 6.683, 0.939, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (873, 'alteracion', 'HND', 2004, 7299003, 25910108120, 7.206, 0.987, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (874, 'alteracion', 'HND', 2005, 7478362, 27704981594, 6.837, 0.914, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (875, 'alteracion', 'HND', 2006, 7656832, 29769398424, 7.698, 1.005, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (876, 'alteracion', 'HND', 2007, 7834806, 31871721735, 8.216, 1.049, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (877, 'alteracion', 'HND', 2008, 8012590, 33484306097, 8.533, 1.065, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (878, 'alteracion', 'HND', 2009, 8189904, 32923391943, 8.03, 0.981, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (879, 'alteracion', 'HND', 2010, 8365881, 34409603132, 8.107, 0.969, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (880, 'alteracion', 'HND', 2011, 8540587, 35990758725, 8.857, 1.037, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (881, 'alteracion', 'HND', 2012, 8715081, 37443688294, 9.108, 1.045, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (882, 'alteracion', 'HND', 2013, 8889276, 38446700070, 9.328, 1.049, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (883, 'alteracion', 'HND', 2014, 9063127, 39484545761, 9.503, 1.049, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (884, 'alteracion', 'HND', 2015, 9237306, 40757802007, 10.898, 1.18, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (885, 'alteracion', 'HND', 2016, 9412380, 42125312119, 9.861, 1.048, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (886, 'alteracion', 'HND', 2017, 9588144, 43936103834, 9.997, 1.043, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (887, 'alteracion', 'HND', 2018, 9765209, 45477892182, 9.741, 0.997, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (888, 'alteracion', 'HND', 2019, 9943637, 46684518271, 10.877, 1.094, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (889, 'alteracion', 'HND', 2020, 10119638, 42499283305, 10.036, 0.992, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (890, 'alteracion', 'HND', 2021, 10289881, 47826185166, 11.117, 1.08, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (891, 'alteracion', 'HND', 2022, 10463880, 49738252980, 11.898, 1.137, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (892, 'alteracion', 'MEX', 1990, 82820170, 823577476195, 314.822, 3.801, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (893, 'alteracion', 'MEX', 1991, 84430565, 865148747123, 327.336, 3.877, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (894, 'alteracion', 'MEX', 1992, 86044806, 902108311201, 331.101, 3.848, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (895, 'alteracion', 'MEX', 1993, 87653817, 925343285645, 335.879, 3.832, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (896, 'alteracion', 'MEX', 1994, 89259202, 972991932169, 350.446, 3.926, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (897, 'alteracion', 'MEX', 1995, 90862449, 916478942218, 330.121, 3.633, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (898, 'alteracion', 'MEX', 1996, 92452700, 971219776949, 341.203, 3.691, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (899, 'alteracion', 'MEX', 1997, 94021204, 1045710706219, 362.235, 3.853, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (900, 'alteracion', 'MEX', 1998, 95575242, 1105636637948, 380.105, 3.977, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (901, 'alteracion', 'MEX', 1999, 97115710, 1156619631372, 384.472, 3.959, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (902, 'alteracion', 'MEX', 2000, 98625553, 1241194674661, 390.054, 3.955, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (903, 'alteracion', 'MEX', 2001, 100099101, 1251502726420, 406.426, 4.06, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (904, 'alteracion', 'MEX', 2002, 101548627, 1275458026881, 409.121, 4.029, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (905, 'alteracion', 'MEX', 2003, 102978517, 1306677417369, 435.012, 4.224, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (906, 'alteracion', 'MEX', 2004, 104394131, 1373060298988, 437.54, 4.191, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (907, 'alteracion', 'MEX', 2005, 105811504, 1427140428046, 462.684, 4.373, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (908, 'alteracion', 'MEX', 2006, 107253666, 1510732401129, 473.768, 4.417, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (909, 'alteracion', 'MEX', 2007, 108774356, 1572479287017, 473.973, 4.357, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (910, 'alteracion', 'MEX', 2008, 110374286, 1607479004533, 473.128, 4.287, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (911, 'alteracion', 'MEX', 2009, 111999720, 1543820957956, 459.458, 4.102, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (912, 'alteracion', 'MEX', 2010, 113623898, 1638271507559, 456.992, 4.022, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (913, 'alteracion', 'MEX', 2011, 115243503, 1716088331953, 483.652, 4.197, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (914, 'alteracion', 'MEX', 2012, 116818208, 1774999946047, 501.196, 4.29, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (915, 'alteracion', 'MEX', 2013, 118343572, 1803059285337, 496.361, 4.194, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (916, 'alteracion', 'MEX', 2014, 119784265, 1854551091374, 485.79, 4.056, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (917, 'alteracion', 'MEX', 2015, 121072310, 1916008739051, 481.874, 3.98, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (918, 'alteracion', 'MEX', 2016, 122251344, 1961906742138, 482.488, 3.947, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (919, 'alteracion', 'MEX', 2017, 123400052, 2007719438156, 466.95, 3.784, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (920, 'alteracion', 'MEX', 2018, 124573713, 2051539127317, 472.169, 3.79, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (921, 'alteracion', 'MEX', 2019, 125762978, 2047701179708, 472.84, 3.76, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (922, 'alteracion', 'MEX', 2020, 126799053, 1880176557054, 431.898, 3.406, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (923, 'alteracion', 'MEX', 2021, 127648151, 1973141022977, 453.187, 3.55, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (924, 'alteracion', 'MEX', 2022, 128613116, 2033437602787, 464.296, 3.61, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (925, 'alteracion', 'NIC', 1990, 4162566, 8348404000, 2.057, 0.494, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (926, 'alteracion', 'NIC', 1991, 4259636, 8483399893, 1.992, 0.468, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (927, 'alteracion', 'NIC', 1992, 4357031, 8668809931, 2.377, 0.546, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (928, 'alteracion', 'NIC', 1993, 4453733, 8788659513, 2.283, 0.513, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (929, 'alteracion', 'NIC', 1994, 4549317, 9239788720, 2.518, 0.553, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (930, 'alteracion', 'NIC', 1995, 4642933, 9966535313, 2.758, 0.594, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (931, 'alteracion', 'NIC', 1996, 4729979, 10785595274, 2.849, 0.602, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (932, 'alteracion', 'NIC', 1997, 4809574, 11415412840, 3.115, 0.648, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (933, 'alteracion', 'NIC', 1998, 4883659, 12049925222, 3.408, 0.698, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (934, 'alteracion', 'NIC', 1999, 4954021, 13130550582, 3.623, 0.731, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (935, 'alteracion', 'NIC', 2000, 5022636, 13909591678, 3.735, 0.744, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (936, 'alteracion', 'NIC', 2001, 5087827, 14579899402, 3.935, 0.773, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (937, 'alteracion', 'NIC', 2002, 5149914, 14954188068, 4.001, 0.777, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (938, 'alteracion', 'NIC', 2003, 5210970, 15599450900, 4.347, 0.834, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (939, 'alteracion', 'NIC', 2004, 5272909, 16722815302, 4.403, 0.835, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (940, 'alteracion', 'NIC', 2005, 5342108, 17753885555, 4.29, 0.803, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (941, 'alteracion', 'NIC', 2006, 5418857, 18819405708, 4.443, 0.82, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (942, 'alteracion', 'NIC', 2007, 5497247, 20171035929, 4.576, 0.832, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (943, 'alteracion', 'NIC', 2008, 5576597, 21118480099, 4.386, 0.787, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (944, 'alteracion', 'NIC', 2009, 5656602, 20900358446, 4.472, 0.791, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (945, 'alteracion', 'NIC', 2010, 5737451, 21950676457, 4.49, 0.783, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (946, 'alteracion', 'NIC', 2011, 5819051, 23734874000, 4.829, 0.83, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (947, 'alteracion', 'NIC', 2012, 5901290, 25065728000, 4.578, 0.776, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (948, 'alteracion', 'NIC', 2013, 5983852, 26206803000, 4.63, 0.774, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (949, 'alteracion', 'NIC', 2014, 6066493, 27402565000, 4.764, 0.785, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (950, 'alteracion', 'NIC', 2015, 6149417, 28748328000, 5.46, 0.888, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (951, 'alteracion', 'NIC', 2016, 6232664, 29929662026, 5.433, 0.872, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (952, 'alteracion', 'NIC', 2017, 6316235, 31179621906, 5.481, 0.868, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (953, 'alteracion', 'NIC', 2018, 6400074, 30002714290, 5.218, 0.815, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (954, 'alteracion', 'NIC', 2019, 6483660, 29133575354, 5.282, 0.815, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (955, 'alteracion', 'NIC', 2020, 6565267, 28619004754, 4.772, 0.727, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (956, 'alteracion', 'NIC', 2021, 6644745, 31580275032, 5.332, 0.802, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (957, 'alteracion', 'NIC', 2022, 6730662, 32764782125, 5.53, 0.822, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (958, 'alteracion', 'PAN', 1990, 2455588, 17035767000, 2.625, 1.069, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (959, 'alteracion', 'PAN', 1991, 2508273, 18696766794, 3.096, 1.234, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (960, 'alteracion', 'PAN', 1992, 2561342, 20281943424, 4.102, 1.601, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (961, 'alteracion', 'PAN', 1993, 2615099, 21447805218, 3.757, 1.436, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (962, 'alteracion', 'PAN', 1994, 2669545, 22126487628, 4.143, 1.552, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (963, 'alteracion', 'PAN', 1995, 2724555, 22570156089, 3.616, 1.327, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (964, 'alteracion', 'PAN', 1996, 2780228, 23274084902, 4.397, 1.581, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (965, 'alteracion', 'PAN', 1997, 2836702, 24846156289, 4.572, 1.612, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (966, 'alteracion', 'PAN', 1998, 2893918, 26740256885, 5.872, 2.029, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (967, 'alteracion', 'PAN', 1999, 2951820, 27866809468, 5.589, 1.893, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (968, 'alteracion', 'PAN', 2000, 3010376, 28706485449, 5.665, 1.882, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (969, 'alteracion', 'PAN', 2001, 3069545, 28943056968, 6.935, 2.259, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (970, 'alteracion', 'PAN', 2002, 3129343, 29668000666, 5.746, 1.836, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (971, 'alteracion', 'PAN', 2003, 3189813, 31009621095, 5.947, 1.864, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (972, 'alteracion', 'PAN', 2004, 3251158, 33428600750, 5.552, 1.708, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (973, 'alteracion', 'PAN', 2005, 3313024, 35933065263, 6.793, 2.05, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (974, 'alteracion', 'PAN', 2006, 3375024, 39099565107, 7.333, 2.173, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (975, 'alteracion', 'PAN', 2007, 3437490, 43958183203, 7.218, 2.1, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (976, 'alteracion', 'PAN', 2008, 3500646, 47885663330, 6.809, 1.945, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (977, 'alteracion', 'PAN', 2009, 3564383, 48772972500, 8.051, 2.259, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (978, 'alteracion', 'PAN', 2010, 3628537, 51741885375, 9.06, 2.497, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (979, 'alteracion', 'PAN', 2011, 3693509, 57996520000, 9.899, 2.68, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (980, 'alteracion', 'PAN', 2012, 3759261, 63359010000, 9.54, 2.538, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (981, 'alteracion', 'PAN', 2013, 3825333, 67546261000, 10.274, 2.686, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (982, 'alteracion', 'PAN', 2014, 3892100, 71636840000, 10.693, 2.747, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (983, 'alteracion', 'PAN', 2015, 3960034, 75784011000, 10.652, 2.69, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (984, 'alteracion', 'PAN', 2016, 4029085, 79454188125, 10.334, 2.565, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (985, 'alteracion', 'PAN', 2017, 4098704, 83812229677, 8.384, 2.046, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (986, 'alteracion', 'PAN', 2018, 4167860, 86820962356, 15.544, 3.73, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (987, 'alteracion', 'PAN', 2019, 4234698, 89670319909, 19.504, 4.606, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (988, 'alteracion', 'PAN', 2020, 4293258, 73827064971, 13.534, 3.152, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (989, 'alteracion', 'PAN', 2021, 4345410, 85518149482, 16.701, 3.843, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (990, 'alteracion', 'PAN', 2022, 4400775, 94762119668, 17.334, 3.939, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (991, 'alteracion', 'PRY', 1990, 4035752, 22196120000, 2.137, 0.53, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (992, 'alteracion', 'PRY', 1991, 4144370, 22815091205, 2.105, 0.508, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (993, 'alteracion', 'PRY', 1992, 4253608, 23297733832, 2.578, 0.606, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (994, 'alteracion', 'PRY', 1993, 4362706, 24342699255, 2.916, 0.668, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (995, 'alteracion', 'PRY', 1994, 4471423, 25180861240, 3.401, 0.761, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (996, 'alteracion', 'PRY', 1995, 4579803, 26637512671, 3.925, 0.857, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (997, 'alteracion', 'PRY', 1996, 4687540, 26835505969, 3.706, 0.791, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (998, 'alteracion', 'PRY', 1997, 4794415, 27717303684, 4.114, 0.858, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (999, 'alteracion', 'PRY', 1998, 4900028, 27958225603, 4.407, 0.899, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1000, 'alteracion', 'PRY', 1999, 5003139, 27635393000, 4.384, 0.876, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1001, 'alteracion', 'PRY', 2000, 5100875, 26799187738, 3.611, 0.708, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1002, 'alteracion', 'PRY', 2001, 5187690, 27438613750, 3.717, 0.716, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1003, 'alteracion', 'PRY', 2002, 5261334, 31664872141, 3.879, 0.737, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1004, 'alteracion', 'PRY', 2003, 5326437, 33135448282, 4.037, 0.758, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1005, 'alteracion', 'PRY', 2004, 5388181, 34591080511, 4.069, 0.755, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1006, 'alteracion', 'PRY', 2005, 5448100, 35443580706, 3.783, 0.694, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1007, 'alteracion', 'PRY', 2006, 5505145, 37261533412, 4.04, 0.734, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1008, 'alteracion', 'PRY', 2007, 5559385, 39406021841, 4.195, 0.755, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1009, 'alteracion', 'PRY', 2008, 5613577, 42050621581, 4.368, 0.778, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1010, 'alteracion', 'PRY', 2009, 5671243, 40509009629, 4.609, 0.813, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1011, 'alteracion', 'PRY', 2010, 5737973, 45961696292, 5.102, 0.889, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1012, 'alteracion', 'PRY', 2011, 5814632, 48113309093, 5.294, 0.91, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1013, 'alteracion', 'PRY', 2012, 5897011, 47772664940, 5.236, 0.888, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1014, 'alteracion', 'PRY', 2013, 5982447, 51734453611, 5.261, 0.879, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1015, 'alteracion', 'PRY', 2014, 6069819, 54476893712, 5.55, 0.914, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1016, 'alteracion', 'PRY', 2015, 6159106, 56087783311, 6.152, 0.999, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1017, 'alteracion', 'PRY', 2016, 6249129, 58481604773, 7.307, 1.169, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1018, 'alteracion', 'PRY', 2017, 6338658, 61294571103, 8.09, 1.276, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1019, 'alteracion', 'PRY', 2018, 6427382, 63258456042, 8.665, 1.348, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1020, 'alteracion', 'PRY', 2019, 6515059, 63004153609, 8.419, 1.292, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1021, 'alteracion', 'PRY', 2020, 6603741, 62487519891, 7.972, 1.207, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1022, 'alteracion', 'PRY', 2021, 6684184, 64997640183, 8.531, 1.276, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1023, 'alteracion', 'PRY', 2022, 6760460, 65127634644, 7.904, 1.169, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1024, 'alteracion', 'PER', 1990, 22014772, 103572000000, 21.434, 0.974, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1025, 'alteracion', 'PER', 1991, 22483784, 108468600578, 20.798, 0.925, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1026, 'alteracion', 'PER', 1992, 22946345, 110495351335, 21, 0.915, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1027, 'alteracion', 'PER', 1993, 23413783, 92121419172, 23.892, 1.02, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1028, 'alteracion', 'PER', 1994, 23881497, 103509723878, 24.188, 1.013, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1029, 'alteracion', 'PER', 1995, 24348922, 111333590886, 25.378, 1.042, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1030, 'alteracion', 'PER', 1996, 24811174, 114659592873, 24.838, 1.001, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1031, 'alteracion', 'PER', 1997, 25274149, 122417899136, 27.89, 1.104, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1032, 'alteracion', 'PER', 1998, 25738101, 122316689368, 28.238, 1.097, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1033, 'alteracion', 'PER', 1999, 26186499, 124629013218, 29.716, 1.135, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1034, 'alteracion', 'PER', 2000, 26598328, 128561599053, 28.806, 1.083, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1035, 'alteracion', 'PER', 2001, 26964610, 130005019162, 25.41, 0.942, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1036, 'alteracion', 'PER', 2002, 27288211, 137911092694, 25.774, 0.945, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1037, 'alteracion', 'PER', 2003, 27580485, 144583674826, 25.087, 0.91, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1038, 'alteracion', 'PER', 2004, 27852190, 152840586065, 28.727, 1.031, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1039, 'alteracion', 'PER', 2005, 28101175, 163489485317, 30.504, 1.086, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1040, 'alteracion', 'PER', 2006, 28324488, 176775277493, 28.527, 1.007, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1041, 'alteracion', 'PER', 2007, 28530704, 192942634714, 34.688, 1.216, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1042, 'alteracion', 'PER', 2008, 28719038, 211009673563, 35.84, 1.248, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1043, 'alteracion', 'PER', 2009, 28896819, 212830474173, 39.723, 1.375, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1044, 'alteracion', 'PER', 2010, 29086021, 230353256282, 42.851, 1.473, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1045, 'alteracion', 'PER', 2011, 29304083, 244711917914, 42.405, 1.447, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1046, 'alteracion', 'PER', 2012, 29550367, 259737230567, 45.783, 1.549, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1047, 'alteracion', 'PER', 2013, 29817908, 274939626306, 43.218, 1.449, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1048, 'alteracion', 'PER', 2014, 30115825, 281488723310, 49.837, 1.655, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1049, 'alteracion', 'PER', 2015, 30457598, 290642734598, 49.5, 1.625, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1050, 'alteracion', 'PER', 2016, 30866497, 302131843581, 52.841, 1.712, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1051, 'alteracion', 'PER', 2017, 31324639, 309742529723, 54.972, 1.755, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1052, 'alteracion', 'PER', 2018, 31897590, 322061010919, 56.314, 1.765, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1053, 'alteracion', 'PER', 2019, 32449302, 329252610797, 58.59, 1.806, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1054, 'alteracion', 'PER', 2020, 32838577, 292988745490, 45.806, 1.395, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1055, 'alteracion', 'PER', 2021, 33155883, 332691638600, 56.706, 1.71, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1056, 'alteracion', 'PER', 2022, 33475436, 341677633395, 61.583, 1.84, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1057, 'alteracion', 'URY', 1990, 3104404, 32048550000, 4.035, 1.3, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1058, 'alteracion', 'URY', 1991, 3122357, 33068762787, 4.599, 1.473, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1059, 'alteracion', 'URY', 1992, 3139704, 35598179277, 5.206, 1.658, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1060, 'alteracion', 'URY', 1993, 3156351, 36471137081, 4.487, 1.422, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1061, 'alteracion', 'URY', 1994, 3172839, 39036401631, 4.07, 1.283, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1062, 'alteracion', 'URY', 1995, 3189438, 38399568880, 4.609, 1.445, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1063, 'alteracion', 'URY', 1996, 3206329, 40381614675, 5.465, 1.704, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1064, 'alteracion', 'URY', 1997, 3223349, 42411759380, 5.567, 1.727, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1065, 'alteracion', 'URY', 1998, 3239286, 44280079225, 5.702, 1.76, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1066, 'alteracion', 'URY', 1999, 3254020, 43167608203, 6.748, 2.074, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1067, 'alteracion', 'URY', 2000, 3266212, 42357504785, 5.303, 1.623, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1068, 'alteracion', 'URY', 2001, 3274257, 40598224745, 5.088, 1.554, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1069, 'alteracion', 'URY', 2002, 3278868, 37250866884, 4.598, 1.402, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1070, 'alteracion', 'URY', 2003, 3281188, 37483201754, 4.574, 1.394, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1071, 'alteracion', 'URY', 2004, 3283157, 39270203111, 5.622, 1.712, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1072, 'alteracion', 'URY', 2005, 3285776, 41988118660, 5.803, 1.766, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1073, 'alteracion', 'URY', 2006, 3289508, 43608062782, 6.67, 2.028, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1074, 'alteracion', 'URY', 2007, 3295155, 46197426762, 6.015, 1.825, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1075, 'alteracion', 'URY', 2008, 3302184, 49265998696, 8.265, 2.503, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1076, 'alteracion', 'URY', 2009, 3310093, 50291695148, 8.045, 2.431, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1077, 'alteracion', 'URY', 2010, 3318581, 54642867455, 6.402, 1.929, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1078, 'alteracion', 'URY', 2011, 3326829, 57427770581, 7.745, 2.328, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1079, 'alteracion', 'URY', 2012, 3335406, 59459565927, 8.634, 2.589, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1080, 'alteracion', 'URY', 2013, 3345335, 62217298965, 7.531, 2.251, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1081, 'alteracion', 'URY', 2014, 3356343, 64232518554, 6.735, 2.007, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1082, 'alteracion', 'URY', 2015, 3368022, 64470831197, 6.786, 2.015, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1083, 'alteracion', 'URY', 2016, 3379279, 65560386931, 6.568, 1.944, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1084, 'alteracion', 'URY', 2017, 3388444, 66627711123, 6.199, 1.829, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1085, 'alteracion', 'URY', 2018, 3394538, 66946183643, 6.618, 1.95, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1086, 'alteracion', 'URY', 2019, 3397206, 67180494669, 6.456, 1.9, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1087, 'alteracion', 'URY', 2020, 3398966, 63072414563, 6.524, 1.919, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1088, 'alteracion', 'URY', 2021, 3396693, 65848852721, 7.888, 2.322, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1089, 'alteracion', 'URY', 2022, 3390913, 69066228178, 7.563, 2.23, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1090, 'alteracion', 'VEN', 1990, 19827005, 256078525417, 121.707, 6.138, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1091, 'alteracion', 'VEN', 1991, 20304898, 282132286314, 115.1, 5.669, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1092, 'alteracion', 'VEN', 1992, 20780946, 301055402293, 105.468, 5.075, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1093, 'alteracion', 'VEN', 1993, 21254525, 303263920492, 123.704, 5.82, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1094, 'alteracion', 'VEN', 1994, 21725186, 297728620446, 119.68, 5.509, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1095, 'alteracion', 'VEN', 1995, 22193822, 310657285215, 125.611, 5.66, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1096, 'alteracion', 'VEN', 1996, 22662117, 311633007305, 118.783, 5.241, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1097, 'alteracion', 'VEN', 1997, 23131691, 332907949755, 133.679, 5.779, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1098, 'alteracion', 'VEN', 1998, 23601341, 335631906948, 138.679, 5.876, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1099, 'alteracion', 'VEN', 1999, 24066595, 316971287567, 142.214, 5.909, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1100, 'alteracion', 'VEN', 2000, 24526707, 330236189305, 141.704, 5.778, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1101, 'alteracion', 'VEN', 2001, 24979934, 343312598582, 129.343, 5.178, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1102, 'alteracion', 'VEN', 2002, 25435674, 314003719638, 163.163, 6.415, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1103, 'alteracion', 'VEN', 2003, 25892710, 291333920302, 153.224, 5.918, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1104, 'alteracion', 'VEN', 2004, 26340843, 346317458927, 141.039, 5.354, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1105, 'alteracion', 'VEN', 2005, 26785797, 383570387195, 146.69, 5.476, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1106, 'alteracion', 'VEN', 2006, 27224691, 423878563812, 153.581, 5.641, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1107, 'alteracion', 'VEN', 2007, 27649369, 462276737389, 151.98, 5.497, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1108, 'alteracion', 'VEN', 2008, 28053694, 488287068325, 153.355, 5.466, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1109, 'alteracion', 'VEN', 2009, 28438296, 474358611901, 149.67, 5.263, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1110, 'alteracion', 'VEN', 2010, 28813101, 477591738082, 187.218, 6.498, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1111, 'alteracion', 'VEN', 2011, 29185220, 502688619769, 172.012, 5.894, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1112, 'alteracion', 'VEN', 2012, 29553829, 530969916373, 183.885, 6.222, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1113, 'alteracion', 'VEN', 2013, 29912195, 538100828642, 213.728, 7.145, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1114, 'alteracion', 'VEN', 2014, 30254080, 517147151484, 193.21, 6.386, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1115, 'alteracion', 'VEN', 2015, 30573968, 484975458402, 180.951, 5.918, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1116, 'alteracion', 'VEN', 2016, 30765719, 402335647692, 162.431, 5.28, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1117, 'alteracion', 'VEN', 2017, 30565331, 339285602968, 148.918, 4.872, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1118, 'alteracion', 'VEN', 2018, 29807591, 272599019803, 118.826, 3.986, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1119, 'alteracion', 'VEN', 2019, 28938096, 197170883456, 123.118, 4.255, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1120, 'alteracion', 'VEN', 2020, 28444080, 138029481377, 93.44, 3.285, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1121, 'alteracion', 'VEN', 2021, 28237830, 138656126606, 103.557, 3.667, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1122, 'alteracion', 'VEN', 2022, 28213015, 149682062815, 108.39, 3.842, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1123, 'duplicado', 'ARG', 1990, 32755907, 338751144000, 112.786, 3.443, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1124, 'duplicado', 'ARG', 1991, 33230293, 376057930424, 118.606, 3.569, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1125, 'duplicado', 'ARG', 1992, 33693532, 416679827242, 122.023, 3.622, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1126, 'duplicado', 'ARG', 1993, 34152719, 444780261628, 119.575, 3.501, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1127, 'duplicado', 'ARG', 1994, 34613492, 472926751991, 119.752, 3.46, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1128, 'duplicado', 'ARG', 1995, 35070016, 461601030169, 126.764, 3.615, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1129, 'duplicado', 'ARG', 1996, 35513795, 489406483416, 133.164, 3.75, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1130, 'duplicado', 'ARG', 1997, 35947790, 531526379817, 138.365, 3.849, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1131, 'duplicado', 'ARG', 1998, 36372862, 554567078807, 141.301, 3.885, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1132, 'duplicado', 'ARG', 1999, 36794687, 538270560194, 150.232, 4.083, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1133, 'duplicado', 'ARG', 2000, 37213986, 536480965694, 145.905, 3.921, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1134, 'duplicado', 'ARG', 2001, 37624817, 514867255248, 134.015, 3.562, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1135, 'duplicado', 'ARG', 2002, 38029345, 460558541367, 123.728, 3.253, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1136, 'duplicado', 'ARG', 2003, 38424283, 503104157615, 133.571, 3.476, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1137, 'duplicado', 'ARG', 2004, 38815915, 550306327169, 156.294, 4.027, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1138, 'duplicado', 'ARG', 2005, 39216786, 601050418142, 160.684, 4.097, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1139, 'duplicado', 'ARG', 2006, 39622113, 652296814311, 172.704, 4.359, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1140, 'duplicado', 'ARG', 2007, 40016767, 714725198062, 172.291, 4.305, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1141, 'duplicado', 'ARG', 2008, 40424151, 747157417513, 186.778, 4.62, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1142, 'duplicado', 'ARG', 2009, 40854832, 705920838368, 177.781, 4.352, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1143, 'duplicado', 'ARG', 2010, 41288694, 785785170150, 185.707, 4.498, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1144, 'duplicado', 'ARG', 2011, 41730655, 837742673804, 188.263, 4.511, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1145, 'duplicado', 'ARG', 2012, 42161718, 829147409948, 189.39, 4.492, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1146, 'duplicado', 'ARG', 2013, 42582453, 849088398588, 188.474, 4.426, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1147, 'duplicado', 'ARG', 2014, 43024071, 827750786191, 187.515, 4.358, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1148, 'duplicado', 'ARG', 2015, 43477011, 850356641236, 190.77, 4.388, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1149, 'duplicado', 'ARG', 2016, 43900312, 832669278245, 188.978, 4.305, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1150, 'duplicado', 'ARG', 2017, 44288898, 856142153676, 185.992, 4.2, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1151, 'duplicado', 'ARG', 2018, 44654876, 833736983405, 180.665, 4.046, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1152, 'duplicado', 'ARG', 2019, 44973469, 817053926667, 178.894, 3.978, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1153, 'duplicado', 'ARG', 2020, 45191960, 735814250460, 162.88, 3.604, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1154, 'duplicado', 'ARG', 2021, 45312282, 812324184006, 188.674, 4.164, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1155, 'duplicado', 'ARG', 2022, 45407904, 854914363923, 186.453, 4.106, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1156, 'duplicado', 'BOL', 1990, 7130143, 23021797458, 10.047, 1.409, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1157, 'duplicado', 'BOL', 1991, 7280294, 24300991136, 10.531, 1.447, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1158, 'duplicado', 'BOL', 1992, 7430337, 24762215565, 11.054, 1.488, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1159, 'duplicado', 'BOL', 1993, 7579196, 25872205207, 11.573, 1.527, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1160, 'duplicado', 'BOL', 1994, 7727320, 27129137815, 9.668, 1.251, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1161, 'duplicado', 'BOL', 1995, 7874676, 28456929800, 9.052, 1.15, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1162, 'duplicado', 'BOL', 1996, 8021742, 29770158709, 10.053, 1.253, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1163, 'duplicado', 'BOL', 1997, 8167911, 31321344983, 11.766, 1.441, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1164, 'duplicado', 'BOL', 1998, 8313400, 32973947605, 11.286, 1.358, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1165, 'duplicado', 'BOL', 1999, 8459810, 33199090219, 10.98, 1.298, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1166, 'duplicado', 'BOL', 2000, 8606330, 34126236477, 8.486, 0.986, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1167, 'duplicado', 'BOL', 2001, 8752740, 34794954024, 8.8, 1.005, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1168, 'duplicado', 'BOL', 2002, 8900358, 35770128530, 10.463, 1.176, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1169, 'duplicado', 'BOL', 2003, 9050703, 36849589696, 11.034, 1.219, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1170, 'duplicado', 'BOL', 2004, 9204297, 38518211935, 11.106, 1.207, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1171, 'duplicado', 'BOL', 2005, 9360758, 40366066215, 12.366, 1.321, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1172, 'duplicado', 'BOL', 2006, 9521685, 42467223163, 12.453, 1.308, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1173, 'duplicado', 'BOL', 2007, 9685960, 44577390720, 12.81, 1.322, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1174, 'duplicado', 'BOL', 2008, 9850859, 47500614555, 13.075, 1.327, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1175, 'duplicado', 'BOL', 2009, 10016279, 49290119749, 13.692, 1.367, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1176, 'duplicado', 'BOL', 2010, 10182345, 51541502268, 14.871, 1.46, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1177, 'duplicado', 'BOL', 2011, 10348931, 54437027542, 16.085, 1.554, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1178, 'duplicado', 'BOL', 2012, 10515814, 57225289193, 17.576, 1.671, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1179, 'duplicado', 'BOL', 2013, 10682612, 61114326124, 17.819, 1.668, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1180, 'duplicado', 'BOL', 2014, 10848889, 64451770571, 19.926, 1.837, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1181, 'duplicado', 'BOL', 2015, 11014707, 67582198248, 19.919, 1.808, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1182, 'duplicado', 'BOL', 2016, 11180020, 70463901130, 21.374, 1.912, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1183, 'duplicado', 'BOL', 2017, 11344591, 73419862854, 22.263, 1.962, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1184, 'duplicado', 'BOL', 2018, 11508370, 76521114837, 22.609, 1.965, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1185, 'duplicado', 'BOL', 2019, 11671386, 78217588630, 22.668, 1.942, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1186, 'duplicado', 'BOL', 2020, 11816301, 71382934039, 18.341, 1.552, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1187, 'duplicado', 'BOL', 2021, 11937369, 75741579784, 21.778, 1.824, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1188, 'duplicado', 'BOL', 2022, 12077156, 78165311428, 23.416, 1.939, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1189, 'duplicado', 'BRA', 1990, 149143223, 1185475140000, 218.658, 1.466, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1190, 'duplicado', 'BRA', 1991, 151724253, 1213090136106, 229.394, 1.512, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1191, 'duplicado', 'BRA', 1992, 154275077, 1221828516629, 233.601, 1.514, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1192, 'duplicado', 'BRA', 1993, 156794574, 1298220757545, 244.306, 1.558, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1193, 'duplicado', 'BRA', 1994, 159265011, 1391783970549, 254.002, 1.595, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1194, 'duplicado', 'BRA', 1995, 161735079, 1468835128486, 268.678, 1.661, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1195, 'duplicado', 'BRA', 1996, 164202549, 1520364859776, 289.311, 1.762, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1196, 'duplicado', 'BRA', 1997, 166661662, 1591956040321, 306.949, 1.842, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1197, 'duplicado', 'BRA', 1998, 169159651, 1617675773756, 317.359, 1.876, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1198, 'duplicado', 'BRA', 1999, 171641544, 1645887982219, 327.256, 1.907, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1199, 'duplicado', 'BRA', 2000, 174018278, 1739728033832, 340.183, 1.955, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1200, 'duplicado', 'BRA', 2001, 176301201, 1785513006345, 346.166, 1.963, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1201, 'duplicado', 'BRA', 2002, 178503485, 1861742323845, 347.765, 1.948, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1202, 'duplicado', 'BRA', 2003, 180622688, 1904932706436, 344.645, 1.908, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1203, 'duplicado', 'BRA', 2004, 182675144, 2038447931287, 361.434, 1.979, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1204, 'duplicado', 'BRA', 2005, 184688101, 2129214530430, 364.371, 1.973, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1205, 'duplicado', 'BRA', 2006, 186653099, 2240805319046, 368.871, 1.976, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1206, 'duplicado', 'BRA', 2007, 188552311, 2405626901513, 390.573, 2.071, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1207, 'duplicado', 'BRA', 2008, 190367297, 2559842659987, 412.638, 2.168, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1208, 'duplicado', 'BRA', 2009, 192079958, 2589568436235, 389.775, 2.029, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1209, 'duplicado', 'BRA', 2010, 193701931, 2820492538862, 440.269, 2.273, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1210, 'duplicado', 'BRA', 2011, 195284736, 2968455007203, 461.911, 2.365, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1211, 'duplicado', 'BRA', 2012, 196876113, 3025484250011, 497.468, 2.527, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1212, 'duplicado', 'BRA', 2013, 198478290, 3116394665745, 531.569, 2.678, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1213, 'duplicado', 'BRA', 2014, 200085126, 3132099937531, 556.526, 2.781, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1214, 'duplicado', 'BRA', 2015, 201675534, 3021043246476, 528.174, 2.619, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1215, 'duplicado', 'BRA', 2016, 203218108, 2922076150345, 491.745, 2.42, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1216, 'duplicado', 'BRA', 2017, 204703440, 2960731613785, 497.152, 2.429, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1217, 'duplicado', 'BRA', 2018, 206107265, 3013541086239, 476.437, 2.312, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1218, 'duplicado', 'BRA', 2019, 207455459, 3050327159562, 476.73, 2.298, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1219, 'duplicado', 'BRA', 2020, 208660845, 2950377451264, 445.645, 2.136, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1220, 'duplicado', 'BRA', 2021, 209550291, 3097565215045, 496.151, 2.368, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1221, 'duplicado', 'BRA', 2022, 210306411, 3187412907763, 480.648, 2.285, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1222, 'duplicado', 'CHL', 1990, 13437181, 133955187000, 33.095, 2.463, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1223, 'duplicado', 'CHL', 1991, 13662482, 143694660776, 31.207, 2.284, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1224, 'duplicado', 'CHL', 1992, 13884579, 160277244361, 32.305, 2.327, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1225, 'duplicado', 'CHL', 1993, 14102276, 170385338997, 34.321, 2.434, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1226, 'duplicado', 'CHL', 1994, 14316263, 178942754051, 38.404, 2.683, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1227, 'duplicado', 'CHL', 1995, 14527382, 196694148759, 41.834, 2.88, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1228, 'duplicado', 'CHL', 1996, 14734049, 209865805164, 48.648, 3.302, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1229, 'duplicado', 'CHL', 1997, 14932436, 222279419403, 56.305, 3.771, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1230, 'duplicado', 'CHL', 1998, 15127799, 227977542773, 57.738, 3.817, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1231, 'duplicado', 'CHL', 1999, 15319311, 224771940848, 61.811, 4.035, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1232, 'duplicado', 'CHL', 2000, 15503638, 233340518904, 58.591, 3.779, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1233, 'duplicado', 'CHL', 2001, 15683852, 239642803054, 53.014, 3.38, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1234, 'duplicado', 'CHL', 2002, 15857926, 243288829547, 54.971, 3.466, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1235, 'duplicado', 'CHL', 2003, 16024755, 250723122339, 55.533, 3.465, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1236, 'duplicado', 'CHL', 2004, 16187324, 264146071325, 59.653, 3.685, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1237, 'duplicado', 'CHL', 2005, 16348780, 278000705012, 61.296, 3.749, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1238, 'duplicado', 'CHL', 2006, 16509195, 293258343549, 64.209, 3.889, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1239, 'duplicado', 'CHL', 2007, 16671571, 305709457316, 70.634, 4.237, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1240, 'duplicado', 'CHL', 2008, 16838987, 314032357531, 70.696, 4.198, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1241, 'duplicado', 'CHL', 2009, 17009730, 306660166266, 65.861, 3.872, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1242, 'duplicado', 'CHL', 2010, 17181463, 321457401232, 71.465, 4.159, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1243, 'duplicado', 'CHL', 2011, 17351810, 338708860136, 78.35, 4.515, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1244, 'duplicado', 'CHL', 2012, 17519116, 359556383692, 79.588, 4.543, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1245, 'duplicado', 'CHL', 2013, 17687006, 371454072393, 81.596, 4.613, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1246, 'duplicado', 'CHL', 2014, 17864192, 378114271615, 77.773, 4.354, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1247, 'duplicado', 'CHL', 2015, 18047630, 386251266445, 81.812, 4.533, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1248, 'duplicado', 'CHL', 2016, 18267225, 393022253885, 84.509, 4.626, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1249, 'duplicado', 'CHL', 2017, 18558868, 398359518680, 84.453, 4.551, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1250, 'duplicado', 'CHL', 2018, 18893185, 414254051745, 84.689, 4.483, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1251, 'duplicado', 'CHL', 2019, 19197748, 417331966568, 92.013, 4.793, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1252, 'duplicado', 'CHL', 2020, 19370621, 391686945225, 80.612, 4.162, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1253, 'duplicado', 'CHL', 2021, 19456323, 437659188270, 83.992, 4.317, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1254, 'duplicado', 'CHL', 2022, 19553033, 448338105532, 82.676, 4.228, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1255, 'duplicado', 'COL', 1990, 32440064, 253538201000, 56.062, 1.728, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1256, 'duplicado', 'COL', 1991, 33098373, 259415683485, 55.862, 1.688, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1257, 'duplicado', 'COL', 1992, 33760571, 270562880339, 60.461, 1.791, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1258, 'duplicado', 'COL', 1993, 34441479, 286025318326, 62.374, 1.811, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1259, 'duplicado', 'COL', 1994, 35127408, 300636179033, 65.772, 1.872, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1260, 'duplicado', 'COL', 1995, 35804670, 316101744239, 62.131, 1.735, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1261, 'duplicado', 'COL', 1996, 36462740, 322403822039, 62.387, 1.711, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1262, 'duplicado', 'COL', 1997, 37121155, 333997136300, 67.968, 1.831, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1263, 'duplicado', 'COL', 1998, 37792169, 335365604121, 68.359, 1.809, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1264, 'duplicado', 'COL', 1999, 38454861, 321583145089, 57.975, 1.508, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1265, 'duplicado', 'COL', 2000, 39089939, 330615619673, 58.939, 1.508, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1266, 'duplicado', 'COL', 2001, 39709263, 336096684249, 59.191, 1.491, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1267, 'duplicado', 'COL', 2002, 40324684, 344517683680, 58.036, 1.439, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1268, 'duplicado', 'COL', 2003, 40937426, 357889195415, 59.588, 1.456, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1269, 'duplicado', 'COL', 2004, 41543177, 376728225954, 56.9, 1.37, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1270, 'duplicado', 'COL', 2005, 42128978, 394076061209, 62.66, 1.487, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1271, 'duplicado', 'COL', 2006, 42691081, 420283862175, 65.071, 1.524, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1272, 'duplicado', 'COL', 2007, 43235374, 448731322364, 62.059, 1.435, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1273, 'duplicado', 'COL', 2008, 43758805, 464038717488, 69.008, 1.577, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1274, 'duplicado', 'COL', 2009, 44271543, 471326580093, 73.907, 1.669, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1275, 'duplicado', 'COL', 2010, 44777325, 489870174161, 77.516, 1.731, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1276, 'duplicado', 'COL', 2011, 45259614, 521323240921, 77.496, 1.712, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1277, 'duplicado', 'COL', 2012, 45715807, 541722649583, 80.583, 1.763, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1278, 'duplicado', 'COL', 2013, 46151583, 569534665242, 87.525, 1.896, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1279, 'duplicado', 'COL', 2014, 46565426, 595158021031, 94.171, 2.022, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1280, 'duplicado', 'COL', 2015, 46969938, 612750891790, 92.911, 1.978, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1281, 'duplicado', 'COL', 2016, 47437513, 625545111723, 94.734, 1.997, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1282, 'duplicado', 'COL', 2017, 48131076, 634046295892, 74.44, 1.547, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1283, 'duplicado', 'COL', 2018, 49024463, 650303209362, 89.217, 1.82, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1284, 'duplicado', 'COL', 2019, 49907987, 671028388046, 101.932, 2.042, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1285, 'duplicado', 'COL', 2020, 50629997, 622365414246, 93.629, 1.849, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1286, 'duplicado', 'COL', 2021, 51188174, 690925195330, 103.415, 2.02, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1287, 'duplicado', 'COL', 2022, 51737944, 742716953392, 101.544, 1.963, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1288, 'duplicado', 'CRI', 1990, 3121707, 22906633594, 3.019, 0.967, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1289, 'duplicado', 'CRI', 1991, 3202182, 23392535070, 3.315, 1.035, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1290, 'duplicado', 'CRI', 1992, 3284261, 25455642664, 3.762, 1.146, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1291, 'duplicado', 'CRI', 1993, 3367436, 27068748885, 3.885, 1.154, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1292, 'duplicado', 'CRI', 1994, 3451122, 28250615652, 5.191, 1.504, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1293, 'duplicado', 'CRI', 1995, 3535179, 29404437442, 4.793, 1.356, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1294, 'duplicado', 'CRI', 1996, 3619012, 29695504987, 4.698, 1.298, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1295, 'duplicado', 'CRI', 1997, 3701713, 31327517132, 4.905, 1.325, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1296, 'duplicado', 'CRI', 1998, 3782840, 33453800269, 5.162, 1.365, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1297, 'duplicado', 'CRI', 1999, 3862103, 34758013094, 5.365, 1.389, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1298, 'duplicado', 'CRI', 2000, 3937737, 36043077867, 5.429, 1.379, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1299, 'duplicado', 'CRI', 2001, 4008951, 37338984417, 5.689, 1.419, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1300, 'duplicado', 'CRI', 2002, 4075710, 38566391693, 6.324, 1.552, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1301, 'duplicado', 'CRI', 2003, 4138791, 40104618605, 6.643, 1.605, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1302, 'duplicado', 'CRI', 2004, 4200079, 41810218746, 6.7, 1.595, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1303, 'duplicado', 'CRI', 2005, 4261240, 43414436973, 6.4, 1.502, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1304, 'duplicado', 'CRI', 2006, 4321337, 46549505108, 7.041, 1.629, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1305, 'duplicado', 'CRI', 2007, 4380250, 50253055044, 7.674, 1.752, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1306, 'duplicado', 'CRI', 2008, 4440058, 52514579539, 7.767, 1.749, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1307, 'duplicado', 'CRI', 2009, 4499788, 51990443852, 7.547, 1.677, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1308, 'duplicado', 'CRI', 2010, 4555965, 54669051273, 7.577, 1.663, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1309, 'duplicado', 'CRI', 2011, 4609834, 56719502938, 7.374, 1.6, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1310, 'duplicado', 'CRI', 2012, 4663930, 59489116143, 7.348, 1.576, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1311, 'duplicado', 'CRI', 2013, 4716153, 60973369897, 7.726, 1.638, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1312, 'duplicado', 'CRI', 2014, 4767126, 63133053443, 7.827, 1.642, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1313, 'duplicado', 'CRI', 2015, 4818045, 65438671759, 7.457, 1.548, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1314, 'duplicado', 'CRI', 2016, 4867003, 68189707920, 8.068, 1.658, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1315, 'duplicado', 'CRI', 2017, 4913177, 71025038908, 8.219, 1.673, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1316, 'duplicado', 'CRI', 2018, 4957813, 72883048113, 8.19, 1.652, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1317, 'duplicado', 'CRI', 2019, 4999549, 74645366733, 7.841, 1.568, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1318, 'duplicado', 'CRI', 2020, 5034323, 71455765338, 7.059, 1.402, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1319, 'duplicado', 'CRI', 2021, 5059991, 77015741091, 8.037, 1.588, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1320, 'duplicado', 'CRI', 2022, 5081764, 80345898158, 8.346, 1.642, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1321, 'duplicado', 'CRI', 2022, 5081764, 80345898158, 8.346, 1.642, true);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1322, 'duplicado', 'ECU', 1990, 10473674, 64188502782, 18.3, 1.747, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1323, 'duplicado', 'ECU', 1991, 10702377, 67933582437, 18.386, 1.718, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1324, 'duplicado', 'ECU', 1992, 10930128, 70873835048, 19.414, 1.776, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1325, 'duplicado', 'ECU', 1993, 11154283, 72804333284, 18.021, 1.616, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1326, 'duplicado', 'ECU', 1994, 11372197, 76428090430, 14.562, 1.28, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1327, 'duplicado', 'ECU', 1995, 11590519, 78692037555, 22.042, 1.902, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1328, 'duplicado', 'ECU', 1996, 11810954, 80612101466, 25.139, 2.128, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1329, 'duplicado', 'ECU', 1997, 12031129, 84682917021, 21.707, 1.804, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1330, 'duplicado', 'ECU', 1998, 12251188, 88055994335, 23.264, 1.899, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1331, 'duplicado', 'ECU', 1999, 12470800, 84464765477, 22.195, 1.78, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1332, 'duplicado', 'ECU', 2000, 12689215, 85978888021, 21.191, 1.67, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1333, 'duplicado', 'ECU', 2001, 12910736, 90060703680, 23.732, 1.838, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1334, 'duplicado', 'ECU', 2002, 13138473, 94404507340, 25.312, 1.927, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1335, 'duplicado', 'ECU', 2003, 13372304, 97642542688, 27.692, 2.071, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1336, 'duplicado', 'ECU', 2004, 13608700, 106393261231, 30.354, 2.23, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1337, 'duplicado', 'ECU', 2005, 13846162, 112798230080, 31.788, 2.296, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1338, 'duplicado', 'ECU', 2006, 14086138, 118581678982, 31.002, 2.201, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1339, 'duplicado', 'ECU', 2007, 14328783, 122016284055, 35.18, 2.455, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1340, 'duplicado', 'ECU', 2008, 14575201, 130654762337, 31.253, 2.144, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1341, 'duplicado', 'ECU', 2009, 14825960, 132310294703, 34.507, 2.327, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1342, 'duplicado', 'ECU', 2010, 15076697, 137913290159, 37.308, 2.475, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1343, 'duplicado', 'ECU', 2011, 15326232, 149795272280, 37.358, 2.438, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1344, 'duplicado', 'ECU', 2012, 15572195, 158246726051, 35.875, 2.304, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1345, 'duplicado', 'ECU', 2013, 15807132, 166075183974, 38.24, 2.419, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1346, 'duplicado', 'ECU', 2014, 16035127, 172367775440, 42.258, 2.635, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1347, 'duplicado', 'ECU', 2015, 16266229, 172538423301, 40.116, 2.466, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1348, 'duplicado', 'ECU', 2016, 16505142, 170423090933, 38.291, 2.32, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1349, 'duplicado', 'ECU', 2017, 16759515, 174458721084, 38.247, 2.282, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1350, 'duplicado', 'ECU', 2018, 17049542, 176707497535, 37.808, 2.218, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1351, 'duplicado', 'ECU', 2019, 17340017, 176728682555, 39.532, 2.28, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1352, 'duplicado', 'ECU', 2020, 17546058, 162965075602, 31.521, 1.796, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1353, 'duplicado', 'ECU', 2021, 17682454, 169866634253, 37.422, 2.116, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1354, 'duplicado', 'ECU', 2022, 17823900, 175028884708, 40.377, 2.265, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1355, 'duplicado', 'SLV', 1990, 5399728, 17260964768, 2.522, 0.467, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1356, 'duplicado', 'SLV', 1991, 5495081, 18153449125, 3.201, 0.582, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1357, 'duplicado', 'SLV', 1992, 5585611, 19825256603, 3.357, 0.601, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1358, 'duplicado', 'SLV', 1993, 5659959, 21604952339, 4.014, 0.709, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1359, 'duplicado', 'SLV', 1994, 5714138, 23258530978, 4.531, 0.793, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1360, 'duplicado', 'SLV', 1995, 5762135, 25119269330, 5.019, 0.871, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1361, 'duplicado', 'SLV', 1996, 5805286, 25931149474, 4.447, 0.766, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1362, 'duplicado', 'SLV', 1997, 5844578, 27444887250, 5.431, 0.929, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1363, 'duplicado', 'SLV', 1998, 5880786, 28907125564, 5.744, 0.977, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1364, 'duplicado', 'SLV', 1999, 5913908, 30355223155, 5.6, 0.947, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1365, 'duplicado', 'SLV', 2000, 5943363, 31478454275, 5.677, 0.955, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1366, 'duplicado', 'SLV', 2001, 5968058, 32499941192, 5.859, 0.982, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1367, 'duplicado', 'SLV', 2002, 5986629, 33751219265, 6.065, 1.013, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1368, 'duplicado', 'SLV', 2003, 5998597, 35029541311, 6.422, 1.071, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1369, 'duplicado', 'SLV', 2004, 6004673, 36185189370, 6.238, 1.039, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1370, 'duplicado', 'SLV', 2005, 6005583, 38001442916, 6.287, 1.047, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1371, 'duplicado', 'SLV', 2006, 6002321, 40054319005, 6.711, 1.118, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1372, 'duplicado', 'SLV', 2007, 6009820, 42202462933, 6.845, 1.139, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1373, 'duplicado', 'SLV', 2008, 6029302, 43393063628, 6.407, 1.063, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1374, 'duplicado', 'SLV', 2009, 6048284, 42668179532, 6.305, 1.042, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1375, 'duplicado', 'SLV', 2010, 6068253, 43862777197, 6.301, 1.038, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1376, 'duplicado', 'SLV', 2011, 6090128, 45520507146, 6.492, 1.066, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1377, 'duplicado', 'SLV', 2012, 6113977, 46608113564, 6.484, 1.061, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1378, 'duplicado', 'SLV', 2013, 6138845, 48017379514, 6.076, 0.99, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1379, 'duplicado', 'SLV', 2014, 6162952, 49026874064, 6.146, 0.997, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1380, 'duplicado', 'SLV', 2015, 6183675, 50319726389, 6.663, 1.077, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1381, 'duplicado', 'SLV', 2016, 6200808, 51794877474, 6.59, 1.063, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1382, 'duplicado', 'SLV', 2017, 6213538, 53295513328, 5.96, 0.959, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1383, 'duplicado', 'SLV', 2018, 6219803, 55053057931, 6.467, 1.04, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1384, 'duplicado', 'SLV', 2019, 6222316, 56393644127, 7.656, 1.23, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1385, 'duplicado', 'SLV', 2020, 6234679, 51960808936, 6.192, 0.993, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1386, 'duplicado', 'SLV', 2021, 6255780, 57771997522, 7.088, 1.133, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1387, 'duplicado', 'SLV', 2022, 6280316, 59270934820, 8.016, 1.276, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1388, 'duplicado', 'GTM', 1990, 9024775, 46309390000, 4.716, 0.523, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1389, 'duplicado', 'GTM', 1991, 9272592, 47626497282, 4.815, 0.519, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1390, 'duplicado', 'GTM', 1992, 9522265, 50269786731, 5.846, 0.614, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1391, 'duplicado', 'GTM', 1993, 9779760, 52486732016, 5.619, 0.575, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1392, 'duplicado', 'GTM', 1994, 10043713, 54315587488, 6.683, 0.665, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1393, 'duplicado', 'GTM', 1995, 10312999, 56765526295, 7.132, 0.692, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1394, 'duplicado', 'GTM', 1996, 10583528, 58480373177, 6.554, 0.619, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1395, 'duplicado', 'GTM', 1997, 10857754, 61054671663, 7.475, 0.688, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1396, 'duplicado', 'GTM', 1998, 11139147, 64142605771, 8.646, 0.776, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1397, 'duplicado', 'GTM', 1999, 11422977, 66910781466, 8.984, 0.786, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1398, 'duplicado', 'GTM', 2000, 11697592, 68731616093, 9.771, 0.835, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1399, 'duplicado', 'GTM', 2001, 11969423, 70402333033, 10.191, 0.851, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1400, 'duplicado', 'GTM', 2002, 12246923, 73303957428, 10.723, 0.876, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1401, 'duplicado', 'GTM', 2003, 12525843, 75388396403, 10.474, 0.836, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1402, 'duplicado', 'GTM', 2004, 12807409, 78142886190, 11.104, 0.867, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1403, 'duplicado', 'GTM', 2005, 13087637, 80920955084, 12.046, 0.92, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1404, 'duplicado', 'GTM', 2006, 13367455, 85238080655, 12.187, 0.912, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1405, 'duplicado', 'GTM', 2007, 13652042, 90511916055, 12.117, 0.888, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1406, 'duplicado', 'GTM', 2008, 13935172, 93386251977, 10.735, 0.77, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1407, 'duplicado', 'GTM', 2009, 14215614, 93773785204, 11.725, 0.825, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1408, 'duplicado', 'GTM', 2010, 14500118, 96390296358, 10.817, 0.746, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1409, 'duplicado', 'GTM', 2011, 14792123, 100335200000, 10.979, 0.742, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1410, 'duplicado', 'GTM', 2012, 15089639, 103492749162, 11.332, 0.751, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1411, 'duplicado', 'GTM', 2013, 15387339, 107099471666, 12.472, 0.811, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1412, 'duplicado', 'GTM', 2014, 15681725, 111858970345, 13.393, 0.854, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1413, 'duplicado', 'GTM', 2015, 15971745, 116436247567, 15.405, 0.965, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1414, 'duplicado', 'GTM', 2016, 16268761, 119554400888, 16.477, 1.013, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1415, 'duplicado', 'GTM', 2017, 16567363, 123236680953, 16.943, 1.023, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1416, 'duplicado', 'GTM', 2018, 16845688, 127435350812, 18.278, 1.085, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1417, 'duplicado', 'GTM', 2019, 17103803, 132535316516, 19.228, 1.124, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1418, 'duplicado', 'GTM', 2020, 17357331, 130197392340, 17.126, 0.987, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1419, 'duplicado', 'GTM', 2021, 17598652, 140588440273, 19.957, 1.134, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1420, 'duplicado', 'GTM', 2022, 17847877, 146224632616, 18.788, 1.053, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1421, 'duplicado', 'HND', 1990, 4980493, 14201085625, 2.503, 0.503, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1422, 'duplicado', 'HND', 1991, 5123797, 14777670050, 2.508, 0.49, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1423, 'duplicado', 'HND', 1992, 5271437, 15733343099, 2.831, 0.537, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1424, 'duplicado', 'HND', 1993, 5423253, 16847892598, 3.009, 0.555, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1425, 'duplicado', 'HND', 1994, 5579247, 16756478908, 3.372, 0.604, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1426, 'duplicado', 'HND', 1995, 5739636, 17579243982, 3.935, 0.686, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1427, 'duplicado', 'HND', 1996, 5903962, 18358896091, 3.866, 0.655, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1428, 'duplicado', 'HND', 1997, 6071458, 19427979548, 4.015, 0.661, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1429, 'duplicado', 'HND', 1998, 6234436, 20150664632, 4.86, 0.78, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1430, 'duplicado', 'HND', 1999, 6400470, 19928432930, 4.797, 0.749, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1431, 'duplicado', 'HND', 2000, 6577781, 21239307387, 5.025, 0.764, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1432, 'duplicado', 'HND', 2001, 6757992, 21992955509, 5.671, 0.839, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1433, 'duplicado', 'HND', 2002, 6938866, 22983633152, 5.935, 0.855, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1434, 'duplicado', 'HND', 2003, 7119213, 24205428089, 6.683, 0.939, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1435, 'duplicado', 'HND', 2004, 7299003, 25910108120, 7.206, 0.987, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1436, 'duplicado', 'HND', 2005, 7478362, 27704981594, 6.837, 0.914, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1437, 'duplicado', 'HND', 2006, 7656832, 29769398424, 7.698, 1.005, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1438, 'duplicado', 'HND', 2007, 7834806, 31871721735, 8.216, 1.049, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1439, 'duplicado', 'HND', 2008, 8012590, 33484306097, 8.533, 1.065, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1440, 'duplicado', 'HND', 2009, 8189904, 32923391943, 8.03, 0.981, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1441, 'duplicado', 'HND', 2010, 8365881, 34409603132, 8.107, 0.969, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1442, 'duplicado', 'HND', 2011, 8540587, 35990758725, 8.857, 1.037, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1443, 'duplicado', 'HND', 2012, 8715081, 37443688294, 9.108, 1.045, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1444, 'duplicado', 'HND', 2013, 8889276, 38446700070, 9.328, 1.049, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1445, 'duplicado', 'HND', 2014, 9063127, 39484545761, 9.503, 1.049, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1446, 'duplicado', 'HND', 2015, 9237306, 40757802007, 10.898, 1.18, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1447, 'duplicado', 'HND', 2016, 9412380, 42125312119, 9.861, 1.048, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1448, 'duplicado', 'HND', 2017, 9588144, 43936103834, 9.997, 1.043, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1449, 'duplicado', 'HND', 2018, 9765209, 45477892182, 9.741, 0.997, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1450, 'duplicado', 'HND', 2019, 9943637, 46684518271, 10.877, 1.094, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1451, 'duplicado', 'HND', 2020, 10119638, 42499283305, 10.036, 0.992, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1452, 'duplicado', 'HND', 2021, 10289881, 47826185166, 11.117, 1.08, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1453, 'duplicado', 'HND', 2022, 10463880, 49738252980, 11.898, 1.137, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1454, 'duplicado', 'MEX', 1990, 82820170, 823577476195, 314.822, 3.801, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1455, 'duplicado', 'MEX', 1991, 84430565, 865148747123, 327.336, 3.877, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1456, 'duplicado', 'MEX', 1992, 86044806, 902108311201, 331.101, 3.848, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1457, 'duplicado', 'MEX', 1993, 87653817, 925343285645, 335.879, 3.832, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1458, 'duplicado', 'MEX', 1994, 89259202, 972991932169, 350.446, 3.926, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1459, 'duplicado', 'MEX', 1995, 90862449, 916478942218, 330.121, 3.633, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1460, 'duplicado', 'MEX', 1996, 92452700, 971219776949, 341.203, 3.691, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1461, 'duplicado', 'MEX', 1997, 94021204, 1045710706219, 362.235, 3.853, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1462, 'duplicado', 'MEX', 1998, 95575242, 1105636637948, 380.105, 3.977, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1463, 'duplicado', 'MEX', 1999, 97115710, 1156619631372, 384.472, 3.959, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1464, 'duplicado', 'MEX', 2000, 98625553, 1241194674661, 390.054, 3.955, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1465, 'duplicado', 'MEX', 2001, 100099101, 1251502726420, 406.426, 4.06, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1466, 'duplicado', 'MEX', 2002, 101548627, 1275458026881, 409.121, 4.029, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1467, 'duplicado', 'MEX', 2003, 102978517, 1306677417369, 435.012, 4.224, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1468, 'duplicado', 'MEX', 2004, 104394131, 1373060298988, 437.54, 4.191, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1469, 'duplicado', 'MEX', 2005, 105811504, 1427140428046, 462.684, 4.373, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1470, 'duplicado', 'MEX', 2006, 107253666, 1510732401129, 473.768, 4.417, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1471, 'duplicado', 'MEX', 2007, 108774356, 1572479287017, 473.973, 4.357, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1472, 'duplicado', 'MEX', 2008, 110374286, 1607479004533, 473.128, 4.287, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1473, 'duplicado', 'MEX', 2009, 111999720, 1543820957956, 459.458, 4.102, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1474, 'duplicado', 'MEX', 2010, 113623898, 1638271507559, 456.992, 4.022, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1475, 'duplicado', 'MEX', 2011, 115243503, 1716088331953, 483.652, 4.197, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1476, 'duplicado', 'MEX', 2012, 116818208, 1774999946047, 501.196, 4.29, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1477, 'duplicado', 'MEX', 2013, 118343572, 1803059285337, 496.361, 4.194, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1478, 'duplicado', 'MEX', 2014, 119784265, 1854551091374, 485.79, 4.056, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1479, 'duplicado', 'MEX', 2015, 121072310, 1916008739051, 481.874, 3.98, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1480, 'duplicado', 'MEX', 2016, 122251344, 1961906742138, 482.488, 3.947, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1481, 'duplicado', 'MEX', 2017, 123400052, 2007719438156, 466.95, 3.784, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1482, 'duplicado', 'MEX', 2018, 124573713, 2051539127317, 472.169, 3.79, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1483, 'duplicado', 'MEX', 2019, 125762978, 2047701179708, 472.84, 3.76, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1484, 'duplicado', 'MEX', 2020, 126799053, 1880176557054, 431.898, 3.406, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1485, 'duplicado', 'MEX', 2021, 127648151, 1973141022977, 453.187, 3.55, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1486, 'duplicado', 'MEX', 2022, 128613116, 2033437602787, 464.296, 3.61, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1487, 'duplicado', 'NIC', 1990, 4162566, 8348404000, 2.057, 0.494, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1488, 'duplicado', 'NIC', 1991, 4259636, 8483399893, 1.992, 0.468, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1489, 'duplicado', 'NIC', 1992, 4357031, 8668809931, 2.377, 0.546, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1490, 'duplicado', 'NIC', 1993, 4453733, 8788659513, 2.283, 0.513, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1491, 'duplicado', 'NIC', 1994, 4549317, 9239788720, 2.518, 0.553, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1492, 'duplicado', 'NIC', 1995, 4642933, 9966535313, 2.758, 0.594, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1493, 'duplicado', 'NIC', 1996, 4729979, 10785595274, 2.849, 0.602, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1494, 'duplicado', 'NIC', 1997, 4809574, 11415412840, 3.115, 0.648, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1495, 'duplicado', 'NIC', 1998, 4883659, 12049925222, 3.408, 0.698, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1496, 'duplicado', 'NIC', 1999, 4954021, 13130550582, 3.623, 0.731, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1497, 'duplicado', 'NIC', 2000, 5022636, 13909591678, 3.735, 0.744, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1498, 'duplicado', 'NIC', 2001, 5087827, 14579899402, 3.935, 0.773, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1499, 'duplicado', 'NIC', 2002, 5149914, 14954188068, 4.001, 0.777, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1500, 'duplicado', 'NIC', 2003, 5210970, 15599450900, 4.347, 0.834, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1501, 'duplicado', 'NIC', 2004, 5272909, 16722815302, 4.403, 0.835, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1502, 'duplicado', 'NIC', 2005, 5342108, 17753885555, 4.29, 0.803, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1503, 'duplicado', 'NIC', 2006, 5418857, 18819405708, 4.443, 0.82, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1504, 'duplicado', 'NIC', 2007, 5497247, 20171035929, 4.576, 0.832, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1505, 'duplicado', 'NIC', 2008, 5576597, 21118480099, 4.386, 0.787, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1506, 'duplicado', 'NIC', 2009, 5656602, 20900358446, 4.472, 0.791, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1507, 'duplicado', 'NIC', 2010, 5737451, 21950676457, 4.49, 0.783, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1508, 'duplicado', 'NIC', 2011, 5819051, 23734874000, 4.829, 0.83, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1509, 'duplicado', 'NIC', 2012, 5901290, 25065728000, 4.578, 0.776, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1510, 'duplicado', 'NIC', 2013, 5983852, 26206803000, 4.63, 0.774, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1511, 'duplicado', 'NIC', 2014, 6066493, 27402565000, 4.764, 0.785, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1512, 'duplicado', 'NIC', 2015, 6149417, 28748328000, 5.46, 0.888, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1513, 'duplicado', 'NIC', 2016, 6232664, 29929662026, 5.433, 0.872, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1514, 'duplicado', 'NIC', 2017, 6316235, 31179621906, 5.481, 0.868, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1515, 'duplicado', 'NIC', 2018, 6400074, 30002714290, 5.218, 0.815, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1516, 'duplicado', 'NIC', 2019, 6483660, 29133575354, 5.282, 0.815, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1517, 'duplicado', 'NIC', 2020, 6565267, 28619004754, 4.772, 0.727, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1518, 'duplicado', 'NIC', 2021, 6644745, 31580275032, 5.332, 0.802, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1519, 'duplicado', 'NIC', 2022, 6730662, 32764782125, 5.53, 0.822, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1520, 'duplicado', 'PAN', 1990, 2455588, 17035767000, 2.625, 1.069, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1521, 'duplicado', 'PAN', 1991, 2508273, 18696766794, 3.096, 1.234, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1522, 'duplicado', 'PAN', 1992, 2561342, 20281943424, 4.102, 1.601, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1523, 'duplicado', 'PAN', 1993, 2615099, 21447805218, 3.757, 1.436, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1524, 'duplicado', 'PAN', 1994, 2669545, 22126487628, 4.143, 1.552, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1525, 'duplicado', 'PAN', 1995, 2724555, 22570156089, 3.616, 1.327, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1526, 'duplicado', 'PAN', 1996, 2780228, 23274084902, 4.397, 1.581, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1527, 'duplicado', 'PAN', 1997, 2836702, 24846156289, 4.572, 1.612, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1528, 'duplicado', 'PAN', 1998, 2893918, 26740256885, 5.872, 2.029, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1529, 'duplicado', 'PAN', 1999, 2951820, 27866809468, 5.589, 1.893, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1530, 'duplicado', 'PAN', 2000, 3010376, 28706485449, 5.665, 1.882, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1531, 'duplicado', 'PAN', 2001, 3069545, 28943056968, 6.935, 2.259, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1532, 'duplicado', 'PAN', 2002, 3129343, 29668000666, 5.746, 1.836, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1533, 'duplicado', 'PAN', 2003, 3189813, 31009621095, 5.947, 1.864, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1534, 'duplicado', 'PAN', 2004, 3251158, 33428600750, 5.552, 1.708, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1535, 'duplicado', 'PAN', 2005, 3313024, 35933065263, 6.793, 2.05, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1536, 'duplicado', 'PAN', 2006, 3375024, 39099565107, 7.333, 2.173, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1537, 'duplicado', 'PAN', 2007, 3437490, 43958183203, 7.218, 2.1, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1538, 'duplicado', 'PAN', 2008, 3500646, 47885663330, 6.809, 1.945, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1539, 'duplicado', 'PAN', 2009, 3564383, 48772972500, 8.051, 2.259, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1540, 'duplicado', 'PAN', 2010, 3628537, 51741885375, 9.06, 2.497, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1541, 'duplicado', 'PAN', 2011, 3693509, 57996520000, 9.899, 2.68, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1542, 'duplicado', 'PAN', 2012, 3759261, 63359010000, 9.54, 2.538, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1543, 'duplicado', 'PAN', 2013, 3825333, 67546261000, 10.274, 2.686, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1544, 'duplicado', 'PAN', 2014, 3892100, 71636840000, 10.693, 2.747, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1545, 'duplicado', 'PAN', 2015, 3960034, 75784011000, 10.652, 2.69, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1546, 'duplicado', 'PAN', 2016, 4029085, 79454188125, 10.334, 2.565, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1547, 'duplicado', 'PAN', 2017, 4098704, 83812229677, 8.384, 2.046, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1548, 'duplicado', 'PAN', 2018, 4167860, 86820962356, 9.715, 2.331, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1549, 'duplicado', 'PAN', 2019, 4234698, 89670319909, 12.19, 2.879, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1550, 'duplicado', 'PAN', 2020, 4293258, 73827064971, 8.459, 1.97, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1551, 'duplicado', 'PAN', 2021, 4345410, 85518149482, 10.438, 2.402, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1552, 'duplicado', 'PAN', 2022, 4400775, 94762119668, 10.834, 2.462, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1553, 'duplicado', 'PRY', 1990, 4035752, 22196120000, 2.137, 0.53, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1554, 'duplicado', 'PRY', 1991, 4144370, 22815091205, 2.105, 0.508, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1555, 'duplicado', 'PRY', 1992, 4253608, 23297733832, 2.578, 0.606, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1556, 'duplicado', 'PRY', 1993, 4362706, 24342699255, 2.916, 0.668, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1557, 'duplicado', 'PRY', 1994, 4471423, 25180861240, 3.401, 0.761, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1558, 'duplicado', 'PRY', 1995, 4579803, 26637512671, 3.925, 0.857, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1559, 'duplicado', 'PRY', 1996, 4687540, 26835505969, 3.706, 0.791, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1560, 'duplicado', 'PRY', 1997, 4794415, 27717303684, 4.114, 0.858, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1561, 'duplicado', 'PRY', 1998, 4900028, 27958225603, 4.407, 0.899, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1562, 'duplicado', 'PRY', 1999, 5003139, 27635393000, 4.384, 0.876, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1563, 'duplicado', 'PRY', 2000, 5100875, 26799187738, 3.611, 0.708, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1564, 'duplicado', 'PRY', 2001, 5187690, 27438613750, 3.717, 0.716, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1565, 'duplicado', 'PRY', 2002, 5261334, 31664872141, 3.879, 0.737, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1566, 'duplicado', 'PRY', 2003, 5326437, 33135448282, 4.037, 0.758, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1567, 'duplicado', 'PRY', 2004, 5388181, 34591080511, 4.069, 0.755, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1568, 'duplicado', 'PRY', 2005, 5448100, 35443580706, 3.783, 0.694, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1569, 'duplicado', 'PRY', 2006, 5505145, 37261533412, 4.04, 0.734, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1570, 'duplicado', 'PRY', 2007, 5559385, 39406021841, 4.195, 0.755, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1571, 'duplicado', 'PRY', 2008, 5613577, 42050621581, 4.368, 0.778, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1572, 'duplicado', 'PRY', 2009, 5671243, 40509009629, 4.609, 0.813, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1573, 'duplicado', 'PRY', 2010, 5737973, 45961696292, 5.102, 0.889, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1574, 'duplicado', 'PRY', 2011, 5814632, 48113309093, 5.294, 0.91, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1575, 'duplicado', 'PRY', 2012, 5897011, 47772664940, 5.236, 0.888, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1576, 'duplicado', 'PRY', 2013, 5982447, 51734453611, 5.261, 0.879, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1577, 'duplicado', 'PRY', 2014, 6069819, 54476893712, 5.55, 0.914, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1578, 'duplicado', 'PRY', 2015, 6159106, 56087783311, 6.152, 0.999, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1579, 'duplicado', 'PRY', 2016, 6249129, 58481604773, 7.307, 1.169, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1580, 'duplicado', 'PRY', 2017, 6338658, 61294571103, 8.09, 1.276, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1581, 'duplicado', 'PRY', 2018, 6427382, 63258456042, 8.665, 1.348, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1582, 'duplicado', 'PRY', 2019, 6515059, 63004153609, 8.419, 1.292, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1583, 'duplicado', 'PRY', 2020, 6603741, 62487519891, 7.972, 1.207, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1584, 'duplicado', 'PRY', 2021, 6684184, 64997640183, 8.531, 1.276, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1585, 'duplicado', 'PRY', 2022, 6760460, 65127634644, 7.904, 1.169, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1586, 'duplicado', 'PER', 1990, 22014772, 103572000000, 21.434, 0.974, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1587, 'duplicado', 'PER', 1991, 22483784, 108468600578, 20.798, 0.925, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1588, 'duplicado', 'PER', 1992, 22946345, 110495351335, 21, 0.915, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1589, 'duplicado', 'PER', 1993, 23413783, 92121419172, 23.892, 1.02, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1590, 'duplicado', 'PER', 1994, 23881497, 103509723878, 24.188, 1.013, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1591, 'duplicado', 'PER', 1995, 24348922, 111333590886, 25.378, 1.042, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1592, 'duplicado', 'PER', 1996, 24811174, 114659592873, 24.838, 1.001, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1593, 'duplicado', 'PER', 1997, 25274149, 122417899136, 27.89, 1.104, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1594, 'duplicado', 'PER', 1998, 25738101, 122316689368, 28.238, 1.097, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1595, 'duplicado', 'PER', 1999, 26186499, 124629013218, 29.716, 1.135, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1596, 'duplicado', 'PER', 2000, 26598328, 128561599053, 28.806, 1.083, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1597, 'duplicado', 'PER', 2001, 26964610, 130005019162, 25.41, 0.942, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1598, 'duplicado', 'PER', 2002, 27288211, 137911092694, 25.774, 0.945, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1599, 'duplicado', 'PER', 2003, 27580485, 144583674826, 25.087, 0.91, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1600, 'duplicado', 'PER', 2004, 27852190, 152840586065, 28.727, 1.031, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1601, 'duplicado', 'PER', 2005, 28101175, 163489485317, 30.504, 1.086, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1602, 'duplicado', 'PER', 2006, 28324488, 176775277493, 28.527, 1.007, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1603, 'duplicado', 'PER', 2007, 28530704, 192942634714, 34.688, 1.216, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1604, 'duplicado', 'PER', 2008, 28719038, 211009673563, 35.84, 1.248, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1605, 'duplicado', 'PER', 2009, 28896819, 212830474173, 39.723, 1.375, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1606, 'duplicado', 'PER', 2010, 29086021, 230353256282, 42.851, 1.473, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1607, 'duplicado', 'PER', 2011, 29304083, 244711917914, 42.405, 1.447, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1608, 'duplicado', 'PER', 2012, 29550367, 259737230567, 45.783, 1.549, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1609, 'duplicado', 'PER', 2013, 29817908, 274939626306, 43.218, 1.449, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1610, 'duplicado', 'PER', 2014, 30115825, 281488723310, 49.837, 1.655, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1611, 'duplicado', 'PER', 2015, 30457598, 290642734598, 49.5, 1.625, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1612, 'duplicado', 'PER', 2016, 30866497, 302131843581, 52.841, 1.712, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1613, 'duplicado', 'PER', 2017, 31324639, 309742529723, 54.972, 1.755, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1614, 'duplicado', 'PER', 2018, 31897590, 322061010919, 56.314, 1.765, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1615, 'duplicado', 'PER', 2019, 32449302, 329252610797, 58.59, 1.806, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1616, 'duplicado', 'PER', 2020, 32838577, 292988745490, 45.806, 1.395, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1617, 'duplicado', 'PER', 2021, 33155883, 332691638600, 56.706, 1.71, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1618, 'duplicado', 'PER', 2022, 33475436, 341677633395, 61.583, 1.84, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1619, 'duplicado', 'URY', 1990, 3104404, 32048550000, 4.035, 1.3, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1620, 'duplicado', 'URY', 1991, 3122357, 33068762787, 4.599, 1.473, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1621, 'duplicado', 'URY', 1992, 3139704, 35598179277, 5.206, 1.658, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1622, 'duplicado', 'URY', 1993, 3156351, 36471137081, 4.487, 1.422, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1623, 'duplicado', 'URY', 1994, 3172839, 39036401631, 4.07, 1.283, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1624, 'duplicado', 'URY', 1995, 3189438, 38399568880, 4.609, 1.445, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1625, 'duplicado', 'URY', 1996, 3206329, 40381614675, 5.465, 1.704, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1626, 'duplicado', 'URY', 1997, 3223349, 42411759380, 5.567, 1.727, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1627, 'duplicado', 'URY', 1998, 3239286, 44280079225, 5.702, 1.76, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1628, 'duplicado', 'URY', 1999, 3254020, 43167608203, 6.748, 2.074, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1629, 'duplicado', 'URY', 2000, 3266212, 42357504785, 5.303, 1.623, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1630, 'duplicado', 'URY', 2001, 3274257, 40598224745, 5.088, 1.554, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1631, 'duplicado', 'URY', 2002, 3278868, 37250866884, 4.598, 1.402, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1632, 'duplicado', 'URY', 2003, 3281188, 37483201754, 4.574, 1.394, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1633, 'duplicado', 'URY', 2004, 3283157, 39270203111, 5.622, 1.712, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1634, 'duplicado', 'URY', 2005, 3285776, 41988118660, 5.803, 1.766, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1635, 'duplicado', 'URY', 2006, 3289508, 43608062782, 6.67, 2.028, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1636, 'duplicado', 'URY', 2007, 3295155, 46197426762, 6.015, 1.825, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1637, 'duplicado', 'URY', 2008, 3302184, 49265998696, 8.265, 2.503, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1638, 'duplicado', 'URY', 2009, 3310093, 50291695148, 8.045, 2.431, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1639, 'duplicado', 'URY', 2010, 3318581, 54642867455, 6.402, 1.929, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1640, 'duplicado', 'URY', 2011, 3326829, 57427770581, 7.745, 2.328, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1641, 'duplicado', 'URY', 2012, 3335406, 59459565927, 8.634, 2.589, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1642, 'duplicado', 'URY', 2013, 3345335, 62217298965, 7.531, 2.251, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1643, 'duplicado', 'URY', 2014, 3356343, 64232518554, 6.735, 2.007, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1644, 'duplicado', 'URY', 2015, 3368022, 64470831197, 6.786, 2.015, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1645, 'duplicado', 'URY', 2016, 3379279, 65560386931, 6.568, 1.944, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1646, 'duplicado', 'URY', 2017, 3388444, 66627711123, 6.199, 1.829, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1647, 'duplicado', 'URY', 2018, 3394538, 66946183643, 6.618, 1.95, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1648, 'duplicado', 'URY', 2019, 3397206, 67180494669, 6.456, 1.9, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1649, 'duplicado', 'URY', 2020, 3398966, 63072414563, 6.524, 1.919, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1650, 'duplicado', 'URY', 2021, 3396693, 65848852721, 7.888, 2.322, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1651, 'duplicado', 'URY', 2021, 3396693, 65848852721, 7.888, 2.322, true);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1652, 'duplicado', 'URY', 2022, 3390913, 69066228178, 7.563, 2.23, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1653, 'duplicado', 'VEN', 1990, 19827005, 256078525417, 121.707, 6.138, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1654, 'duplicado', 'VEN', 1991, 20304898, 282132286314, 115.1, 5.669, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1655, 'duplicado', 'VEN', 1992, 20780946, 301055402293, 105.468, 5.075, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1656, 'duplicado', 'VEN', 1993, 21254525, 303263920492, 123.704, 5.82, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1657, 'duplicado', 'VEN', 1994, 21725186, 297728620446, 119.68, 5.509, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1658, 'duplicado', 'VEN', 1995, 22193822, 310657285215, 125.611, 5.66, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1659, 'duplicado', 'VEN', 1996, 22662117, 311633007305, 118.783, 5.241, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1660, 'duplicado', 'VEN', 1997, 23131691, 332907949755, 133.679, 5.779, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1661, 'duplicado', 'VEN', 1998, 23601341, 335631906948, 138.679, 5.876, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1662, 'duplicado', 'VEN', 1999, 24066595, 316971287567, 142.214, 5.909, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1663, 'duplicado', 'VEN', 2000, 24526707, 330236189305, 141.704, 5.778, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1664, 'duplicado', 'VEN', 2001, 24979934, 343312598582, 129.343, 5.178, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1665, 'duplicado', 'VEN', 2002, 25435674, 314003719638, 163.163, 6.415, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1666, 'duplicado', 'VEN', 2003, 25892710, 291333920302, 153.224, 5.918, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1667, 'duplicado', 'VEN', 2004, 26340843, 346317458927, 141.039, 5.354, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1668, 'duplicado', 'VEN', 2005, 26785797, 383570387195, 146.69, 5.476, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1669, 'duplicado', 'VEN', 2006, 27224691, 423878563812, 153.581, 5.641, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1670, 'duplicado', 'VEN', 2007, 27649369, 462276737389, 151.98, 5.497, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1671, 'duplicado', 'VEN', 2008, 28053694, 488287068325, 153.355, 5.466, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1672, 'duplicado', 'VEN', 2009, 28438296, 474358611901, 149.67, 5.263, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1673, 'duplicado', 'VEN', 2010, 28813101, 477591738082, 187.218, 6.498, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1674, 'duplicado', 'VEN', 2011, 29185220, 502688619769, 172.012, 5.894, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1675, 'duplicado', 'VEN', 2012, 29553829, 530969916373, 183.885, 6.222, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1676, 'duplicado', 'VEN', 2013, 29912195, 538100828642, 213.728, 7.145, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1677, 'duplicado', 'VEN', 2014, 30254080, 517147151484, 193.21, 6.386, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1678, 'duplicado', 'VEN', 2015, 30573968, 484975458402, 180.951, 5.918, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1679, 'duplicado', 'VEN', 2016, 30765719, 402335647692, 162.431, 5.28, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1680, 'duplicado', 'VEN', 2017, 30565331, 339285602968, 148.918, 4.872, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1681, 'duplicado', 'VEN', 2018, 29807591, 272599019803, 118.826, 3.986, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1682, 'duplicado', 'VEN', 2019, 28938096, 197170883456, 123.118, 4.255, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1683, 'duplicado', 'VEN', 2020, 28444080, 138029481377, 93.44, 3.285, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1684, 'duplicado', 'VEN', 2021, 28237830, 138656126606, 103.557, 3.667, false);
INSERT INTO public.emision_anual (id, escenario, iso3, anio, poblacion, pib, co2_mt, co2_pc_t, es_duplicado) VALUES (1685, 'duplicado', 'VEN', 2022, 28213015, 149682062815, 108.39, 3.842, false);


--
-- Data for Name: escenario_def; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.escenario_def (id, titulo, detalle, orden, min_productividad_usd_t, max_co2_pc_t, ventana_ini, ventana_fin, archivo_a, archivo_b) VALUES ('base', 'Base', 'Fuentes originales y regla inicial.', 1, 7000, 2.5, 2018, 2022, 'emisiones_latam.csv', 'paises_latam.json');
INSERT INTO public.escenario_def (id, titulo, detalle, orden, min_productividad_usd_t, max_co2_pc_t, ventana_ini, ventana_fin, archivo_a, archivo_b) VALUES ('alteracion', 'Cambio que altera la decisión', 'Panamá con 60 % más CO2 y Brasil con 30 % más PIB en 2018-2022 (copia modificada de la fuente A).', 2, 7000, 2.5, 2018, 2022, 'emisiones_latam_alterado.csv', 'paises_latam.json');
INSERT INTO public.escenario_def (id, titulo, detalle, orden, min_productividad_usd_t, max_co2_pc_t, ventana_ini, ventana_fin, archivo_a, archivo_b) VALUES ('duplicado', 'Cambio que conserva la decisión', 'Dos filas repetidas (Costa Rica 2022 y Uruguay 2021) en la fuente A; la limpieza las descarta.', 3, 7000, 2.5, 2018, 2022, 'emisiones_latam_duplicado.csv', 'paises_latam.json');


--
-- Data for Name: pais; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.pais (iso3, nombre, subregion, area_km2, capital, sin_litoral, lat, lon) VALUES ('ARG', 'Argentina', 'Sudamérica', 2780400, 'Buenos Aires', false, -34, -64);
INSERT INTO public.pais (iso3, nombre, subregion, area_km2, capital, sin_litoral, lat, lon) VALUES ('BOL', 'Bolivia', 'Sudamérica', 1098581, 'Sucre', true, -17, -65);
INSERT INTO public.pais (iso3, nombre, subregion, area_km2, capital, sin_litoral, lat, lon) VALUES ('BRA', 'Brasil', 'Sudamérica', 8515767, 'Brasília', false, -10, -55);
INSERT INTO public.pais (iso3, nombre, subregion, area_km2, capital, sin_litoral, lat, lon) VALUES ('CHL', 'Chile', 'Sudamérica', 756102, 'Santiago', false, -30, -71);
INSERT INTO public.pais (iso3, nombre, subregion, area_km2, capital, sin_litoral, lat, lon) VALUES ('COL', 'Colombia', 'Sudamérica', 1141748, 'Bogotá', false, 4, -72);
INSERT INTO public.pais (iso3, nombre, subregion, area_km2, capital, sin_litoral, lat, lon) VALUES ('CRI', 'Costa Rica', 'Centroamérica', 51100, 'San José', false, 10, -84);
INSERT INTO public.pais (iso3, nombre, subregion, area_km2, capital, sin_litoral, lat, lon) VALUES ('ECU', 'Ecuador', 'Sudamérica', 276841, 'Quito', false, -2, -77.5);
INSERT INTO public.pais (iso3, nombre, subregion, area_km2, capital, sin_litoral, lat, lon) VALUES ('GTM', 'Guatemala', 'Centroamérica', 108889, 'Guatemala City', false, 15.5, -90.25);
INSERT INTO public.pais (iso3, nombre, subregion, area_km2, capital, sin_litoral, lat, lon) VALUES ('HND', 'Honduras', 'Centroamérica', 112492, 'Tegucigalpa', false, 15, -86.5);
INSERT INTO public.pais (iso3, nombre, subregion, area_km2, capital, sin_litoral, lat, lon) VALUES ('MEX', 'México', 'México', 1964375, 'Mexico City', false, 23, -102);
INSERT INTO public.pais (iso3, nombre, subregion, area_km2, capital, sin_litoral, lat, lon) VALUES ('NIC', 'Nicaragua', 'Centroamérica', 130373, 'Managua', false, 13, -85);
INSERT INTO public.pais (iso3, nombre, subregion, area_km2, capital, sin_litoral, lat, lon) VALUES ('PAN', 'Panamá', 'Centroamérica', 75417, 'Panama City', false, 9, -80);
INSERT INTO public.pais (iso3, nombre, subregion, area_km2, capital, sin_litoral, lat, lon) VALUES ('PER', 'Perú', 'Sudamérica', 1285216, 'Lima', false, -10, -76);
INSERT INTO public.pais (iso3, nombre, subregion, area_km2, capital, sin_litoral, lat, lon) VALUES ('PRY', 'Paraguay', 'Sudamérica', 406752, 'Asunción', true, -23, -58);
INSERT INTO public.pais (iso3, nombre, subregion, area_km2, capital, sin_litoral, lat, lon) VALUES ('SLV', 'El Salvador', 'Centroamérica', 21041, 'San Salvador', false, 13.83333333, -88.91666666);
INSERT INTO public.pais (iso3, nombre, subregion, area_km2, capital, sin_litoral, lat, lon) VALUES ('URY', 'Uruguay', 'Sudamérica', 181034, 'Montevideo', false, -33, -56);
INSERT INTO public.pais (iso3, nombre, subregion, area_km2, capital, sin_litoral, lat, lon) VALUES ('VEN', 'Venezuela', 'Sudamérica', 916445, 'Caracas', false, 8, -66);


--
-- Data for Name: ranking_pais; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.ranking_pais (escenario, iso3, co2_pc_prom_t, productividad_usd_t, cumple, posicion) VALUES ('base', 'CRI', 1.5704, 9534.259352798115, true, 1);
INSERT INTO public.ranking_pais (escenario, iso3, co2_pc_prom_t, productividad_usd_t, cumple, posicion) VALUES ('base', 'URY', 2.0642, 9475.710398984276, true, 2);
INSERT INTO public.ranking_pais (escenario, iso3, co2_pc_prom_t, productividad_usd_t, cumple, posicion) VALUES ('base', 'PAN', 2.4088000000000003, 8339.116437872803, true, 3);
INSERT INTO public.ranking_pais (escenario, iso3, co2_pc_prom_t, productividad_usd_t, cumple, posicion) VALUES ('base', 'SLV', 1.1343999999999999, 7918.079091335159, true, 4);
INSERT INTO public.ranking_pais (escenario, iso3, co2_pc_prom_t, productividad_usd_t, cumple, posicion) VALUES ('base', 'PRY', 1.2584, 7685.411399315514, true, 5);
INSERT INTO public.ranking_pais (escenario, iso3, co2_pc_prom_t, productividad_usd_t, cumple, posicion) VALUES ('base', 'GTM', 1.0766, 7249.977323719974, true, 6);
INSERT INTO public.ranking_pais (escenario, iso3, co2_pc_prom_t, productividad_usd_t, cumple, posicion) VALUES ('base', 'COL', 1.9387999999999999, 6896.230344809561, false, 7);
INSERT INTO public.ranking_pais (escenario, iso3, co2_pc_prom_t, productividad_usd_t, cumple, posicion) VALUES ('base', 'BRA', 2.2798000000000003, 6440.121644441367, false, 8);
INSERT INTO public.ranking_pais (escenario, iso3, co2_pc_prom_t, productividad_usd_t, cumple, posicion) VALUES ('base', 'NIC', 0.7962, 5820.01804373613, false, 9);
INSERT INTO public.ranking_pais (escenario, iso3, co2_pc_prom_t, productividad_usd_t, cumple, posicion) VALUES ('base', 'PER', 1.7032, 5801.7112577500275, false, 10);
INSERT INTO public.ranking_pais (escenario, iso3, co2_pc_prom_t, productividad_usd_t, cumple, posicion) VALUES ('base', 'CHL', 4.3966, 4974.905201966121, false, 11);
INSERT INTO public.ranking_pais (escenario, iso3, co2_pc_prom_t, productividad_usd_t, cumple, posicion) VALUES ('base', 'ECU', 2.1350000000000002, 4614.25465902175, false, 12);
INSERT INTO public.ranking_pais (escenario, iso3, co2_pc_prom_t, productividad_usd_t, cumple, posicion) VALUES ('base', 'ARG', 3.9796, 4516.485370948766, false, 13);
INSERT INTO public.ranking_pais (escenario, iso3, co2_pc_prom_t, productividad_usd_t, cumple, posicion) VALUES ('base', 'MEX', 3.6231999999999998, 4352.353126470653, false, 14);
INSERT INTO public.ranking_pais (escenario, iso3, co2_pc_prom_t, productividad_usd_t, cumple, posicion) VALUES ('base', 'HND', 1.06, 4327.0068736887215, false, 15);
INSERT INTO public.ranking_pais (escenario, iso3, co2_pc_prom_t, productividad_usd_t, cumple, posicion) VALUES ('base', 'BOL', 1.8443999999999998, 3492.5240664448775, false, 16);
INSERT INTO public.ranking_pais (escenario, iso3, co2_pc_prom_t, productividad_usd_t, cumple, posicion) VALUES ('base', 'VEN', 3.807, 1637.2863478534928, false, 17);
INSERT INTO public.ranking_pais (escenario, iso3, co2_pc_prom_t, productividad_usd_t, cumple, posicion) VALUES ('alteracion', 'CRI', 1.5704, 9534.259352798115, true, 1);
INSERT INTO public.ranking_pais (escenario, iso3, co2_pc_prom_t, productividad_usd_t, cumple, posicion) VALUES ('alteracion', 'URY', 2.0642, 9475.710398984276, true, 2);
INSERT INTO public.ranking_pais (escenario, iso3, co2_pc_prom_t, productividad_usd_t, cumple, posicion) VALUES ('alteracion', 'BRA', 2.2798000000000003, 8372.158137773818, true, 3);
INSERT INTO public.ranking_pais (escenario, iso3, co2_pc_prom_t, productividad_usd_t, cumple, posicion) VALUES ('alteracion', 'SLV', 1.1343999999999999, 7918.079091335159, true, 4);
INSERT INTO public.ranking_pais (escenario, iso3, co2_pc_prom_t, productividad_usd_t, cumple, posicion) VALUES ('alteracion', 'PRY', 1.2584, 7685.411399315514, true, 5);
INSERT INTO public.ranking_pais (escenario, iso3, co2_pc_prom_t, productividad_usd_t, cumple, posicion) VALUES ('alteracion', 'GTM', 1.0766, 7249.977323719974, true, 6);
INSERT INTO public.ranking_pais (escenario, iso3, co2_pc_prom_t, productividad_usd_t, cumple, posicion) VALUES ('alteracion', 'COL', 1.9387999999999999, 6896.230344809561, false, 7);
INSERT INTO public.ranking_pais (escenario, iso3, co2_pc_prom_t, productividad_usd_t, cumple, posicion) VALUES ('alteracion', 'NIC', 0.7962, 5820.01804373613, false, 8);
INSERT INTO public.ranking_pais (escenario, iso3, co2_pc_prom_t, productividad_usd_t, cumple, posicion) VALUES ('alteracion', 'PER', 1.7032, 5801.7112577500275, false, 9);
INSERT INTO public.ranking_pais (escenario, iso3, co2_pc_prom_t, productividad_usd_t, cumple, posicion) VALUES ('alteracion', 'PAN', 3.854, 5211.985625065059, false, 10);
INSERT INTO public.ranking_pais (escenario, iso3, co2_pc_prom_t, productividad_usd_t, cumple, posicion) VALUES ('alteracion', 'CHL', 4.3966, 4974.905201966121, false, 11);
INSERT INTO public.ranking_pais (escenario, iso3, co2_pc_prom_t, productividad_usd_t, cumple, posicion) VALUES ('alteracion', 'ECU', 2.1350000000000002, 4614.25465902175, false, 12);
INSERT INTO public.ranking_pais (escenario, iso3, co2_pc_prom_t, productividad_usd_t, cumple, posicion) VALUES ('alteracion', 'ARG', 3.9796, 4516.485370948766, false, 13);
INSERT INTO public.ranking_pais (escenario, iso3, co2_pc_prom_t, productividad_usd_t, cumple, posicion) VALUES ('alteracion', 'MEX', 3.6231999999999998, 4352.353126470653, false, 14);
INSERT INTO public.ranking_pais (escenario, iso3, co2_pc_prom_t, productividad_usd_t, cumple, posicion) VALUES ('alteracion', 'HND', 1.06, 4327.0068736887215, false, 15);
INSERT INTO public.ranking_pais (escenario, iso3, co2_pc_prom_t, productividad_usd_t, cumple, posicion) VALUES ('alteracion', 'BOL', 1.8443999999999998, 3492.5240664448775, false, 16);
INSERT INTO public.ranking_pais (escenario, iso3, co2_pc_prom_t, productividad_usd_t, cumple, posicion) VALUES ('alteracion', 'VEN', 3.807, 1637.2863478534928, false, 17);
INSERT INTO public.ranking_pais (escenario, iso3, co2_pc_prom_t, productividad_usd_t, cumple, posicion) VALUES ('duplicado', 'CRI', 1.5704, 9534.259352798115, true, 1);
INSERT INTO public.ranking_pais (escenario, iso3, co2_pc_prom_t, productividad_usd_t, cumple, posicion) VALUES ('duplicado', 'URY', 2.0642, 9475.710398984276, true, 2);
INSERT INTO public.ranking_pais (escenario, iso3, co2_pc_prom_t, productividad_usd_t, cumple, posicion) VALUES ('duplicado', 'PAN', 2.4088000000000003, 8339.116437872803, true, 3);
INSERT INTO public.ranking_pais (escenario, iso3, co2_pc_prom_t, productividad_usd_t, cumple, posicion) VALUES ('duplicado', 'SLV', 1.1343999999999999, 7918.079091335159, true, 4);
INSERT INTO public.ranking_pais (escenario, iso3, co2_pc_prom_t, productividad_usd_t, cumple, posicion) VALUES ('duplicado', 'PRY', 1.2584, 7685.411399315514, true, 5);
INSERT INTO public.ranking_pais (escenario, iso3, co2_pc_prom_t, productividad_usd_t, cumple, posicion) VALUES ('duplicado', 'GTM', 1.0766, 7249.977323719974, true, 6);
INSERT INTO public.ranking_pais (escenario, iso3, co2_pc_prom_t, productividad_usd_t, cumple, posicion) VALUES ('duplicado', 'COL', 1.9387999999999999, 6896.230344809561, false, 7);
INSERT INTO public.ranking_pais (escenario, iso3, co2_pc_prom_t, productividad_usd_t, cumple, posicion) VALUES ('duplicado', 'BRA', 2.2798000000000003, 6440.121644441367, false, 8);
INSERT INTO public.ranking_pais (escenario, iso3, co2_pc_prom_t, productividad_usd_t, cumple, posicion) VALUES ('duplicado', 'NIC', 0.7962, 5820.01804373613, false, 9);
INSERT INTO public.ranking_pais (escenario, iso3, co2_pc_prom_t, productividad_usd_t, cumple, posicion) VALUES ('duplicado', 'PER', 1.7032, 5801.7112577500275, false, 10);
INSERT INTO public.ranking_pais (escenario, iso3, co2_pc_prom_t, productividad_usd_t, cumple, posicion) VALUES ('duplicado', 'CHL', 4.3966, 4974.905201966121, false, 11);
INSERT INTO public.ranking_pais (escenario, iso3, co2_pc_prom_t, productividad_usd_t, cumple, posicion) VALUES ('duplicado', 'ECU', 2.1350000000000002, 4614.25465902175, false, 12);
INSERT INTO public.ranking_pais (escenario, iso3, co2_pc_prom_t, productividad_usd_t, cumple, posicion) VALUES ('duplicado', 'ARG', 3.9796, 4516.485370948766, false, 13);
INSERT INTO public.ranking_pais (escenario, iso3, co2_pc_prom_t, productividad_usd_t, cumple, posicion) VALUES ('duplicado', 'MEX', 3.6231999999999998, 4352.353126470653, false, 14);
INSERT INTO public.ranking_pais (escenario, iso3, co2_pc_prom_t, productividad_usd_t, cumple, posicion) VALUES ('duplicado', 'HND', 1.06, 4327.0068736887215, false, 15);
INSERT INTO public.ranking_pais (escenario, iso3, co2_pc_prom_t, productividad_usd_t, cumple, posicion) VALUES ('duplicado', 'BOL', 1.8443999999999998, 3492.5240664448775, false, 16);
INSERT INTO public.ranking_pais (escenario, iso3, co2_pc_prom_t, productividad_usd_t, cumple, posicion) VALUES ('duplicado', 'VEN', 3.807, 1637.2863478534928, false, 17);


--
-- Name: bitacora_carga_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.bitacora_carga_id_seq', 1, true);


--
-- Name: emision_anual_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.emision_anual_id_seq', 1685, true);


--
-- Name: bitacora_carga bitacora_carga_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bitacora_carga
    ADD CONSTRAINT bitacora_carga_pkey PRIMARY KEY (id);


--
-- Name: emision_anual emision_anual_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.emision_anual
    ADD CONSTRAINT emision_anual_pkey PRIMARY KEY (id);


--
-- Name: escenario_def escenario_def_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.escenario_def
    ADD CONSTRAINT escenario_def_pkey PRIMARY KEY (id);


--
-- Name: pais pais_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pais
    ADD CONSTRAINT pais_pkey PRIMARY KEY (iso3);


--
-- Name: ranking_pais ranking_pais_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ranking_pais
    ADD CONSTRAINT ranking_pais_pkey PRIMARY KEY (escenario, iso3);


--
-- Name: ix_emision_esc_pais; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ix_emision_esc_pais ON public.emision_anual USING btree (escenario, iso3, anio);


--
-- Name: emision_anual emision_anual_escenario_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.emision_anual
    ADD CONSTRAINT emision_anual_escenario_fkey FOREIGN KEY (escenario) REFERENCES public.escenario_def(id);


--
-- Name: emision_anual emision_anual_iso3_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.emision_anual
    ADD CONSTRAINT emision_anual_iso3_fkey FOREIGN KEY (iso3) REFERENCES public.pais(iso3);


--
-- Name: ranking_pais ranking_pais_escenario_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ranking_pais
    ADD CONSTRAINT ranking_pais_escenario_fkey FOREIGN KEY (escenario) REFERENCES public.escenario_def(id);


--
-- Name: ranking_pais ranking_pais_iso3_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ranking_pais
    ADD CONSTRAINT ranking_pais_iso3_fkey FOREIGN KEY (iso3) REFERENCES public.pais(iso3);


--
-- PostgreSQL database dump complete
--

\unrestrict d6pxsTKChBzOadGXVIw2ggxo56FP1nh98CBPduJrilhYicsbM7q2bNLV9dFaVPL

