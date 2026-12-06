CREATE DOMAIN username AS TEXT CHECK (VALUE ~ '^[a-z0-9]{2,}$');
CREATE DOMAIN groupkey AS TEXT CHECK (VALUE ~ '^[a-z0-9]+(-[a-z0-9]+)*@[-a-z0-9]+\.[a-z]+$');
CREATE DOMAIN color AS CHAR(7) CHECK (VALUE ~ '^#[0-9a-f]{6}$');
CREATE DOMAIN url AS TEXT CHECK (VALUE ~ '^https?://.*$');
CREATE TYPE STATUS AS ENUM ('CONFIRMED', 'TENTATIVE', 'CANCLED');
CREATE TYPE RECURRENCE AS ENUM ('DAILY', 'WEEKLY', 'MONTHLY', 'YEARLY');

CREATE TABLE topic (
    -- incremental IDs instead of UUIDs to make URL:s prettier without having
    -- to generate slugs, since many posts are probably titled similarly
    id              BIGINT      NOT NULL    GENERATED ALWAYS AS IDENTITY,
    published       BOOLEAN     NOT NULL    DEFAULT FALSE,
    publish_time    TIMESTAMPTZ NOT NULL    DEFAULT NOW(),
    edit_time       TIMESTAMPTZ NOT NULL    DEFAULT NOW(),
    mandate         GROUPKEY    NOT NULL,
    title_sv        TEXT        NOT NULL    CHECK (title_sv <> ''),
    title_en        TEXT        NOT NULL    CHECK (title_en <> ''),
    content_sv      TEXT        NOT NULL    CHECK (content_sv <> ''),
    content_en      TEXT        NOT NULL    CHECK (content_en <> ''),

    PRIMARY KEY (id)
);

CREATE TABLE post (
    id                  BIGINT      NOT NULL    GENERATED ALWAYS AS IDENTITY,
    topic               BIGINT      NOT NULL,
    published           BOOLEAN     NOT NULL    DEFAULT FALSE,
    publish_time        TIMESTAMPTZ NOT NULL    DEFAULT NOW(),
    edit_time           TIMESTAMPTZ NOT NULL    DEFAULT NOW(),
    author              USERNAME    NOT NULL,
    title_sv            TEXT        NOT NULL    CHECK (title_sv <> ''),
    title_en            TEXT        NOT NULL    CHECK (title_en <> ''),
    content_sv          TEXT        NOT NULL    CHECK (title_sv <> ''),
    content_en          TEXT        NOT NULL    CHECK (title_en <> ''),
    image               TEXT        NULL,
    notify_discord      BOOLEAN     NOT NULL    DEFAULT TRUE,
    notify_mattermost   BOOLEAN     NOT NULL    DEFAULT TRUE,

    PRIMARY KEY (id),
    FOREIGN KEY (topic) REFERENCES topic (id) ON DELETE CASCADE
);

COMMENT ON COLUMN post.publish_time IS 'Ignored when published is false';
COMMENT ON COLUMN post.content_sv IS 'When NULL, refer back to content of connected post.';
COMMENT ON COLUMN post.content_en IS 'When NULL, refer back to content of connected post.';

CREATE TABLE event (
    id              BIGINT      NOT NULL    GENERATED ALWAYS AS IDENTITY,
    topic           BIGINT      NOT NULL,
    start_time      TIMESTAMPTZ NOT NULL,
    end_time        TIMESTAMPTZ NULL,
    duration        INTERVAL    NULL,
    title_sv        TEXT        NOT NULL    CHECK (title_sv <> ''),
    title_en        TEXT        NOT NULL    CHECK (title_en <> ''),
    description_sv  TEXT        NULL        CHECK (description_sv <> ''),
    description_en  TEXT        NULL        CHECK (description_en <> ''),
    location        TEXT        NOT NULL    CHECK (location <> ''),
    status          STATUS      NOT NULL    DEFAULT 'CONFIRMED',
    url             URL         NULL,
    edit_time       TIMESTAMPTZ NOT NULL    DEFAULT NOW(),
    sequence        INT         NOT NULL    DEFAULT 0,
    recurrence      RECURRENCE  NULL,

    PRIMARY KEY (id),
    FOREIGN KEY (topic) REFERENCES topic (id) ON DELETE CASCADE,
    CHECK (end_time IS NULL OR end_time >= start_time),
    CHECK (end_time IS NOT NULL OR duration IS NOT NULL)
);

COMMENT ON COLUMN event.description_sv IS 'When NULL, refer back to content of connected post.';
COMMENT ON COLUMN event.description_en IS 'When NULL, refer back to content of connected post.';
COMMENT ON COLUMN event.sequence IS 'The number of times the event has been edited';

CREATE TABLE event_exception (
    id              BIGINT      NOT NULL,
    event           TIMESTAMPTZ NOT NULL,
    title_sv        TEXT        NULL        CHECK (title_sv <> ''),
    title_en        TEXT        NULL        CHECK (title_en <> ''),
    description_sv  TEXT        NULL        CHECK (description_sv <> ''),
    description_en  TEXT        NULL        CHECK (description_en <> ''),
    start_time      TIMESTAMPTZ NULL,
    end_time        TIMESTAMPTZ NULL,
    duration        INTERVAL    NULL,
    location        TEXT        NULL        CHECK (location <> ''),
    status          STATUS      NULL,
    url             URL         NULL,

    PRIMARY KEY (id, event),
    FOREIGN KEY (id) REFERENCES event (id) ON DELETE CASCADE,
    CHECK (end_time IS NOT NULL OR duration IS NOT NULL)
);

CREATE TABLE tag (
    id              UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    restricted      BOOLEAN     NOT NULL    DEFAULT FALSE,
    -- An emoji to use as an icon
    icon            CHAR        NULL        CHECK (icon <> ''),
    color           COLOR       NOT NULL    DEFAULT '#ffffff',
    tag             TEXT        NOT NULL    CHECK (tag <> ''),
    parent_tag      UUID        NULL,

    FOREIGN KEY (parent_tag) REFERENCES tag (id) ON DELETE CASCADE
);

CREATE TABLE post_tag (
    post_id         BIGINT      NOT NULL,
    tag_id          UUID        NOT NULL,

    PRIMARY KEY (post_id, tag_id),
    FOREIGN KEY (post_id) REFERENCES post (id) ON DELETE CASCADE,
    FOREIGN KEY (tag_id) REFERENCES tag (id) ON DELETE CASCADE
);

CREATE TABLE event_tag (
    event_id        BIGINT      NOT NULL,
    tag_id          UUID        NOT NULL,

    PRIMARY KEY (event_id, tag_id),
    FOREIGN KEY (event_id) REFERENCES event (id) ON DELETE CASCADE,
    FOREIGN KEY (tag_id) REFERENCES tag (id) ON DELETE CASCADE
);

CREATE TABLE topic_tag (
    topic_id        BIGINT      NOT NULL,
    tag_id          UUID        NOT NULL,

    PRIMARY KEY (topic_id, tag_id),
    FOREIGN KEY (topic_id) REFERENCES topic (id) ON DELETE CASCADE,
    FOREIGN KEY (tag_id) REFERENCES tag (id) ON DELETE CASCADE
);
