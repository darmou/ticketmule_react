import { AxiosResponse } from "axios";
import { Dispatch, ReactNode } from "react";
import AttachmentList from "../components/AttachmentList";

export enum TICKET_STATUS_TYPES  {
    NOT_CLOSED = "NOT_CLOSED",
    CLOSED = "CLOSED"
};

export enum OptionTypes {
    STATUS= "status",
    PRIORITY= "priority",
    GROUP = "group",
    TIME_TYPE = "time_type"
}

export type OptionType = {
    id?: number,
    name: string,
    disabled_at?: string | null
}

export type Result = {
    response: AxiosResponse
}

// Actions dispatched through function-reducer: a store function plus its
// payload keys, e.g. { action_fn: ResourceStore.setFlashMsg, flashMsg: "..." }
export type StoreActionFunction = (props: { state: State } & Record<string, unknown>) => State;

export type Action = {
    action_fn: StoreActionFunction,
    [key: string]: unknown
}

export type Context = {
    dispatch: Dispatch<Action>,
    state: State
}



export type Comment = {
    user: User,
    id?: number,
    comment: string,
    created_at?: string
}


export type Contact = {
    id?: number,
    first_name?: string,
    is_enabled?: boolean,
    disabled_at?: string | null,
    last_name?: string,
    full_name?: string,
    email?: string,
    affiliation?: string,
    mobile_phone?: string,
    office_phone?: string,
    notes?: string,
    updated_at?: string | null
}

export type Attachment = {
    user: User,
    ticket: Ticket,
    id?: number,
    url: string,
    data_file_name: string,
    data_file_size: number,
    download_count: number,
    data_content_type: string,
    created_at?: string,
    updated_at?: string
}

export type Alert = {
    id?: number,
    user_id?: number,
    ticket_id?: number,
    created_at?: string,
    updated_at?: string
}

export type Ticket = {
    id?: number,
    alert?: Alert | null,
    title: string,
    details: string,
    contact?: Contact,
    group?: OptionType,
    status?: OptionType,
    time_type?: OptionType,
    priority?: OptionType,
    owner?: User,
    creator?: User,
    created_at?: string,
    updated_at?: string | null,

    comments?: Comment[] | null,
    attachments?: Attachment[] | null
}

export type User = {
    id?: number,
    username?: string,
    first_name?: string,
    admin?: boolean,
    full_name?: string,
    authentication_token?: string | null,
    last_sign_in_at?: string | null,
    last_sign_in_ip?: string | null,
    last_name?: string,
    time_zone?: string,
    email?: string,
    token?: string | null
}


export type ResourcePageInfo = {
    currentPage?: number,
    resourceCount?: number,
    lastPage?: number,
    perPage?: number,
    letterSelected?: string
}

export enum RESOURCE_TYPES {
    TICKET = 'ticket',
    CONTACT = 'contact',
    USER = 'user'
}

export enum SEND_METHOD  {
    GET= 'GET',
    POST = 'POST',
    PATCH = 'PATCH',
    PUT = 'PUT',
    DELETE = 'DELETE'
}

export enum TICKET_TYPES  {
    OPENED= 'opened',
    CLOSED= 'closed'
};

export type Options = {
    groups?: OptionType[],
    statuses?: OptionType[],
    priorities?: OptionType[],
    time_types?: OptionType[],
    contacts?: Contact[],
    owners?: User[]
}

// react-table column definitions as used across the resource tables
export type TableColumn = {
    Header: string,
    accessor: string
}

// Table rows keyed by column accessor; values are renderable cell content
export type TableRowData = {
    [accessor: string]: ReactNode
}

// Rows passed to TableResource (label/value pairs across two columns)
export type TableResourceRow = {
    heading1?: ReactNode,
    data1?: ReactNode,
    heading2?: ReactNode,
    data2?: ReactNode
}

// Controls receives whichever resource the page is displaying. The
// intersection extras are optional association/flag fields the various
// serializers may carry, so they are simply absent on other resources.
export type ResourceObject = (Ticket | Contact | User) & {
    alert?: Alert | null,
    is_enabled?: boolean,
    first_name?: string,
    last_name?: string,
    full_name?: string
}

export type State = {
    tickets: null | Ticket[],
    flashMsg: null | string,
    ticketPageInfo: ResourcePageInfo,
    contactPageInfo: ResourcePageInfo,
    userPageInfo: ResourcePageInfo,
    contacts: null | Contact[],
    contact: null | Contact,
    ticket: null | Ticket,
    aUser: null | User,
    users: null | User[],
    user: null | User,
    options: null | Options,
    isLoggingOut: null | boolean
}
