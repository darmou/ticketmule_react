import React, { Fragment, useContext } from "react";
import { createPortal } from "react-dom";
import styled from "styled-components";
import { Controller, useForm } from "react-hook-form";
import DatePicker from "react-datepicker";
import { format } from "date-fns";
import PrimaryButton from "../PrimaryButton";
import { useLocation, useNavigate } from "react-router-dom";
import SecondaryButton from "../ComponentLibrary/SecondaryButton";
import { FakeLink } from "../ComponentLibrary/StyledLinks";
import { FieldStyled, Label, StyledRow } from "../ComponentLibrary/FormComponentsStyled";
import { TicketContext } from "../../application";
import ResourceStore from "../../actions/resourceStore";
import "react-datepicker/dist/react-datepicker.css";
import useGetOptions from "../../hooks/useGetOptions";
import usePrevious from "../../hooks/usePrevious";
import { RESOURCE_TYPES } from "../../types/types";
import { AResourceStyled } from "../ComponentLibrary/Resources";

const newResource = (event, navigate, resourceType) => {
    navigate(`/${resourceType}/new`);
};

const InputFeedback = styled.div`
    color: red;
`;

const StyledUL = styled.ul`
    margin-left: -25px;
        
    li {
        margin-bottom: 5px;
    }

    a:link, a:visited {
        color: #4d88cf;
    }
    
    a:hover {
        color: #90af4c;
    }
`;

const GroupSelect = styled.select`
    width: 150px;
`;

const ContactSelect = styled.select`
    width: 200px;
`;

const StatusSelect = styled.select`
    width: 100px;
`;

const PrioritySelect = styled.select`
    width: 80px;
`;

const TimeTypeSelect = styled.select`
    width: 120px;
`;

const OwnedBySelect = styled.select`
    width: 150px;
`;

const FilterForm = styled(AResourceStyled)`
    float: none;
    margin: 15px 0 0;
    width: 100%;
    min-height: 0;
    display: grid;
    grid-template-columns: repeat(auto-fit, minmax(min(180px, 100%), 1fr));
    gap: 12px 16px;

    h2, .filter-actions {
        grid-column: 1 / -1;
    }

    h2 {
        margin-bottom: 0;
    }

    select, input {
        border: 1px solid #ccc;
        height: 29px;
        width: 100%;
        min-width: 0;
        box-sizing: border-box;
    }

    > div {
        min-width: 0;
    }

    .react-datepicker-wrapper, .react-datepicker__input-container {
        display: block;
        width: 100%;
    }

    .filter-actions {
        display: flex;
        align-items: center;
        gap: 8px;
    }
`;

interface Props {
    loggedIn: boolean
}

interface TicketFilterValues {
    search: {
        title: string;
        group_id: string;
        contact_id: string;
        status_id: string;
        priority_id: string;
        time_type_id: string;
        owned_by: string;
        created_at_gte: Date | null;
        created_at_lt: Date | null;
    };
}

const TicketControls = ({loggedIn} : Props) => {
    const { register, handleSubmit, formState: { errors } } = useForm();
    const { options } = useGetOptions(true);
    const filterForm = useForm<TicketFilterValues>({
        defaultValues: {
            search: {
                title: "",
                group_id: "",
                contact_id: "",
                status_id: "",
                priority_id: "",
                time_type_id: "",
                owned_by: "",
                created_at_gte: null,
                created_at_lt: null,
            },
        },
    });
    const { dispatch, state }  = useContext(TicketContext);
    const { user } = state;
    const [showFilterForm, setShowFilterForm] = React.useState(false);
    const navigate = useNavigate();
    const [currentTicketId, setCurrentTicketId] = React.useState();
    const previousTIcketId = usePrevious(currentTicketId);
    const location = useLocation();
    const filterPanel = document.getElementById("ticket-filter-panel");

    React.useEffect(() => {
        setShowFilterForm(false);
    }, [location.pathname]);

    const onFilterFormSubmit = ({search}: TicketFilterValues) => {
        filterForm.clearErrors();
        if (search.created_at_gte && search.created_at_lt && search.created_at_gte > search.created_at_lt) {
            filterForm.setError("search.created_at_lt", {
                type: "validate",
                message: "To date must be on or after From date.",
            });
            return;
        }

        const query = new URLSearchParams();
        Object.entries(search).forEach(([key, value]) => {
            if (value !== "" && value !== null) {
                query.set(`search[${key}]`, value instanceof Date ? format(value, "yyyy-MM-dd") : value);
            }
        });

        const searchString = query.toString();
        dispatch({action_fn: ResourceStore.setSearchString, searchStr: searchString ? `&${searchString}` : "",
            resourceType: RESOURCE_TYPES.TICKET});
    };

    const filterTickets = (type) => {
            setShowFilterForm(false);
            switch (type) {
                case "my_open":
                    dispatch({action_fn: ResourceStore.setSearchString,
                        searchStr: `&search[status_id]=1&search[owned_by]=${user.id}`,
                        resourceType: RESOURCE_TYPES.TICKET});
                    break;
                case "all":
                    dispatch({action_fn: ResourceStore.setSearchString,
                        searchStr: "", resourceType: RESOURCE_TYPES.TICKET});
                    break;
                case "my_closed":
                    dispatch({action_fn: ResourceStore.setSearchString,
                        searchStr: `&search[status_id]=2&search[owned_by]=${user.id}`,
                        resourceType: RESOURCE_TYPES.TICKET});
                    break;
                case "closed":
                    dispatch({action_fn: ResourceStore.setSearchString,
                        searchStr: `&search[status_id]=2`,
                        resourceType: RESOURCE_TYPES.TICKET});
                    break;
            }
    };

    React.useEffect(() => {
            if (previousTIcketId !== currentTicketId) {
                navigate(`/tickets/${currentTicketId}`);
            }
        }
    );

    const isContactsPath = location?.pathname.startsWith('/contacts');
    const isDashboardPath = location?.pathname === '/';
    const isTicketsPath = location?.pathname.startsWith('/tickets');
    const isUsersPath = location?.pathname.startsWith('/users');
    const buttons = (location != null && !location.pathname.includes('/admin')) ?
        (<Fragment>{!isContactsPath && !isUsersPath &&
                <PrimaryButton click={e => newResource(e, navigate, 'tickets')} text="New Ticket"/>}
            {!isTicketsPath &&
                <PrimaryButton click={e => newResource(e, navigate, isUsersPath ? 'users' : 'contacts')}
                               text={isUsersPath ? 'New User' : 'New Contact'}/>}
            {isDashboardPath &&
                <PrimaryButton click={e => newResource(e, navigate, 'users')} text="New User"/>}
        </Fragment>) : null;

    const onSubmit = (values) => {
        setCurrentTicketId(values.jumpId);
    };

    if (loggedIn === false) return null;

    return (<>
        {buttons}
        <RightContainerStyled>
            <h3>Jump to Ticket</h3>
            <form onSubmit={handleSubmit(onSubmit)}>
                <p>
                    <label htmlFor="jumpId"><em>Enter a ticket number:</em></label><br/>
                    <FieldStyled
                        name="jumpId"
                        type="text"
                        FieldStyled
                        {...register("jumpId", {required: true, pattern: /^\d+$/})}
                        className={
                            errors.jumpId ? 'error' : ''
                        }
                    />
                    <SecondaryButton type="submit">
                        Go
                    </SecondaryButton>
                    {errors.jumpId && (
                        <InputFeedback>{(errors.jumpId.type === 'pattern') ? "Must be an integer only."
                            : "Please enter ticket number."}</InputFeedback>
                    )}
                </p>
            </form>

            {(location.pathname.replace(/\/$/, "") === "/tickets") && <>
               <h3>Filter Tickets</h3>
                <StyledUL id="filter-links">
                    <li><FakeLink onClick={() => filterTickets("my_open")}>My Open Tickets</FakeLink>
                    </li>
                    <li><FakeLink onClick={() => filterTickets("my_closed")}>My Closed
                        Tickets</FakeLink></li>
                    <li><FakeLink onClick={() => filterTickets("all")}>All Active Tickets</FakeLink></li>
                    <li><FakeLink onClick={() => filterTickets("closed")}>All Closed Tickets</FakeLink></li>
                    <li><FakeLink onClick={(event) =>
                        {event.stopPropagation();setShowFilterForm(!showFilterForm);}}>Custom Filter...</FakeLink></li>
                </StyledUL>

                {(showFilterForm && filterPanel) && createPortal(<FilterForm as="form"
                    onSubmit={filterForm.handleSubmit(onFilterFormSubmit)} id="ticket-filter"
                    aria-labelledby="ticket-filter-heading">
                    <h2 id="ticket-filter-heading">Custom Filter</h2>
                    <StyledRow marginBottom={3}>
                        <Label as="label" htmlFor="filter-title">Title</Label>
                        <input {...filterForm.register("search.title")} className="textfield" id="filter-title" size={30}
                               type="text"/>
                    </StyledRow>
                    <StyledRow marginBottom={3}>
                        <Label as="label" htmlFor="search_group_id">Group</Label>
                        <GroupSelect {...filterForm.register("search.group_id")}
                            className="selectbox"
                            id="search_group_id">
                            <option value=""/>
                            { (options && Object.prototype.hasOwnProperty.call(options, 'groups')) &&
                            options.groups.filter((group) => group.disabled_at == null).map(group => {
                                return (<option  key={`group_${group.id}`} value={group.id}>{group.name}</option>);
                            })
                            }
                        </GroupSelect>
                    </StyledRow>

                    <StyledRow marginBottom={3}>
                        <Label as="label" htmlFor="search_contact_id">Contact</Label>
                        <ContactSelect {...filterForm.register("search.contact_id")}
                                       className="selectbox"
                                       id="search_contact_id">
                            <option value=""/>
                            { (options && Object.prototype.hasOwnProperty.call(options, 'contacts')) && options.contacts.map(contact => {
                                return (<option key={`contact_${contact.id}`} value={contact.id}>{contact.first_name} {contact.last_name}</option>);
                            })
                            }
                        </ContactSelect>
                    </StyledRow>

                    <StyledRow marginBottom={3}>
                        <Label as="label" htmlFor="search_status_id">Status</Label>
                        <StatusSelect {...filterForm.register("search.status_id")}
                                      className="selectbox"
                                      id="search_status_id">
                            <option value=""/>
                            { (options && Object.prototype.hasOwnProperty.call(options, 'statuses')) &&
                            options.statuses.filter((group) => group.disabled_at == null).map(status => {
                                return (<option  key={`status_${status.id}`} value={status.id}>{status.name}</option>);
                            })
                            }
                        </StatusSelect>
                    </StyledRow>

                    <StyledRow marginBottom={3}>
                        <Label as="label" htmlFor="search_priority_id">Priority</Label>
                        <PrioritySelect {...filterForm.register("search.priority_id")}
                                        className="selectbox"
                                        id="search_priority_id">
                            <option value=""/>
                            { (options && Object.prototype.hasOwnProperty.call(options, 'priorities')) &&
                            options.priorities.filter((group) => group.disabled_at == null).map(priority => {
                                return (<option key={`time_type_${priority.id}`} value={priority.id}>{priority.name}</option>);
                            })
                            }
                        </PrioritySelect>
                    </StyledRow>

                    <StyledRow marginBottom={3}>
                        <Label as="label" htmlFor="search_time_type_id">Time Type</Label>
                        <TimeTypeSelect {...filterForm.register("search.time_type_id")}
                                        className="selectbox"
                                        id="search_time_type_id">
                            <option value=""/>
                            { (options && Object.prototype.hasOwnProperty.call(options, 'time_types')) &&
                            options.time_types.filter((group) => group.disabled_at == null).map(time_type => {
                                return (<option key={`time_type_${time_type.id}`} value={time_type.id}>{time_type.name}</option>);
                            })
                            }
                        </TimeTypeSelect>
                    </StyledRow>

                    <StyledRow marginBottom={3}>
                        <Label as="label" htmlFor="search_owned_by">Owner</Label>
                        <OwnedBySelect {...filterForm.register("search.owned_by")}
                                       className="selectbox"
                                       id="search_owned_by">
                            <option value=""/>
                            { (options && Object.prototype.hasOwnProperty.call(options, 'owners')) && options.owners.map(owner => {
                                return (<option key={`owner_${owner.id}`} value={owner.id}>{owner.username}</option>);
                            })
                            }
                        </OwnedBySelect>
                    </StyledRow>

                    <StyledRow marginBottom={3}>
                        <Label as="label" htmlFor="filter-start">From</Label>
                        <Controller
                            name="search.created_at_gte"
                            control={filterForm.control}
                            render={({ field: {value, onChange}}) => (
                                <DatePicker
                                    id="filter-start"
                                    selected={value}
                                    popperPlacement="top"
                                    dateFormat="yyyy-MM-dd"
                                    onChange={onChange}
                                />
                            )}
                        />
                    </StyledRow>

                    <StyledRow marginBottom={3}>
                        <Label as="label" htmlFor="filter-end">To</Label>

                        <Controller
                            name="search.created_at_lt"
                            control={filterForm.control}
                            render={({ field: { onChange, value } }) => (
                                <DatePicker
                                    id="filter-end"
                                    selected={value}
                                    popperPlacement="top"
                                    dateFormat="yyyy-MM-dd"
                                    onChange={onChange}
                                />
                            )}
                        />
                        {filterForm.formState.errors.search?.created_at_lt && (
                            <InputFeedback role="alert">
                                {filterForm.formState.errors.search.created_at_lt.message}
                            </InputFeedback>
                        )}
                    </StyledRow>

                    <StyledRow marginBottom={3} className="filter-actions">
                        <SecondaryButton id="search_submit" name="commit" type="submit">Submit</SecondaryButton>
                        <FakeLink onClick={() => filterForm.reset()}>Clear Form</FakeLink>
                    </StyledRow>
                </FilterForm>, filterPanel)}
            </>}
        </RightContainerStyled>
    </>);
};

const RightContainerStyled = styled.div`
    margin-top: 20px;
    h3 {
        padding: 0 0 2px 0;
        color: #90af4c;
        border-bottom: 1px dotted #bbb;
        text-shadow: 0 1px 0 #fff;
    }
    
    p {
        color: #666;
    }
    
    em {
        font-style: italic;
    }
`;

export default TicketControls;
