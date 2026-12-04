import React, { useContext } from "react";
import { useQuery } from "react-query";
import TicketmuleNetwork from "../utils/ticketmuleNetworkClass";
import { TicketContext } from "../application";
import { RESOURCE_TYPES } from "../types/types";
import { getQueryKey } from "../utils/displayUtils";
import useGetOptions from "./useGetOptions";

const useGetResource = (id: number, resourceType: RESOURCE_TYPES) => {
    const { state } = useContext(TicketContext);
    const { user } = state;

    const queryKey = getQueryKey(resourceType);
    useGetOptions(true);
    const ticketMule = new TicketmuleNetwork(user);

    const { data, isLoading } = useQuery(queryKey, () =>
        ticketMule.fetchResource(id, `${resourceType}s`), { refetchOnMount: false,
        refetchOnWindowFocus: false, enabled: (user != null) }
    );

    if (data && !isLoading) {
        return data;
    } else {
        return null;
    }
};

export default useGetResource;